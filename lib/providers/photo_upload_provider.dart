import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:adipix/models/Usuario.dart';
import 'package:adipix/models/plan_model.dart';
import 'package:adipix/providers/body_tracking_provider.dart';
import 'package:adipix/providers/plan_provider.dart';
import 'package:adipix/providers/progress_provider.dart';
import 'package:adipix/repositories/picture_repository.dart';
import 'package:adipix/services/alert_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/PhotoUploadState.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';

class PhotoUploadProvider with ChangeNotifier {
  final PlanProvider planProvider;
  VoidCallback? _onCompleteCallback;
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const String _uploadStateKey = 'photo_upload_state';

  final AuthService authService;

  final BodyTrackingProvider bodyTrackingProvider;
  final ProgressProvider progressProvider;

  PhotoUploadState _uploadState = PhotoUploadState(status: UploadStatus.idle);
  PhotoUploadState get uploadState => _uploadState;

  Timer? _pollingTimer;
  String? _currentTaskId;

  bool _errorHandled = true;

  PhotoUploadProvider({
    required this.authService,
    required this.planProvider,
    required this.bodyTrackingProvider,
    required this.progressProvider,
  }) {
    _loadState();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadState() async {
    try {
      final stateJson = await _storage.read(key: _uploadStateKey);
      if (stateJson != null) {
        final stateMap = json.decode(stateJson) as Map<String, dynamic>;
        _uploadState = PhotoUploadState.fromJson(stateMap);
        _currentTaskId = stateMap['currentTaskId'];

        debugPrint('📦 Estado de upload cargado: ${_uploadState.status}');

        if (_uploadState.status == UploadStatus.processing &&
            _currentTaskId != null) {
          debugPrint('🔄 Reanudando polling de task: $_currentTaskId');
          await _startPolling();
        }

        notifyListeners();
      }
    } catch (e) {
      debugPrint('❌ Error cargando estado de upload: $e');
    }
  }

  Future<void> _saveState() async {
    try {
      final stateMap = _uploadState.toJson();
      stateMap['currentTaskId'] = _currentTaskId;

      final stateJson = json.encode(stateMap);

      await _storage.write(key: _uploadStateKey, value: stateJson);
      debugPrint('💾 Estado guardado: ${_uploadState.status}');
    } catch (e) {
      debugPrint('❌ Error guardando estado: $e');
    }
  }

  Future<void> startUpload({
    required String frontalImagePath,
    required String lateralImagePath,
    VoidCallback? onComplete,
    VoidCallback? onMeasuresCalculated,
  }) async {
    final previousData = _uploadState.latestResults;

    _uploadState = PhotoUploadState(
      status: UploadStatus.uploading,
      frontalImagePath: frontalImagePath,
      lateralImagePath: lateralImagePath,
      uploadStartedAt: DateTime.now(),
      previousResults: previousData,
    );
    _onCompleteCallback = onComplete;
    await _saveState();
    notifyListeners();

    await _uploadPhotosInBackground(onMeasuresCalculated: onMeasuresCalculated);
  }

  Future<void> _uploadPhotosInBackground({
    VoidCallback? onMeasuresCalculated,
  }) async {
    ApiResponse<Map<String, dynamic>>? uploadResponse;
    ApiResponse<Map<String, dynamic>>? gptResponse;
    ApiResponse<Map<String, dynamic>>? registerResponse;

    try {
      // --- PASO 1: Subir Fotos y Obtener % Grasa ---
      debugPrint('📤 Iniciando Paso 1: Subiendo fotos...');
      _uploadState = _uploadState.copyWith(status: UploadStatus.uploading);
      await _saveState();
      notifyListeners();

      final frontalFile = File(_uploadState.frontalImagePath!);
      final lateralFile = File(_uploadState.lateralImagePath!);

      if (!await frontalFile.exists()) {
        throw Exception('La foto frontal no existe');
      }
      if (!await lateralFile.exists()) {
        throw Exception('La foto lateral no existe');
      }

      Usuario usuario = authService.user!;
      print(
          "datos del usuario para imagen ${usuario?.edad} ${usuario?.peso} ${usuario?.sexo} ${usuario?.altura}");
      uploadResponse =
          await ApiService.authenticatedMultipartRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint: 'evaluacion/registrar',
        method: 'POST',
        fields: {
          "idUsuario": usuario.id,
          "edad": usuario.edad,
          "peso": usuario.peso,
          "sexo": usuario.sexo,
          "altura": usuario.altura,
          'sisAltura': usuario.sisAltura?.toInt(),
          'sisPeso': usuario.sisPeso?.toInt(),
        },
        files: {
          "imgFrontal": File(frontalFile.path),
          "imgLateral": File(lateralFile.path),
        },
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(minutes: 2));

      if (!uploadResponse.isSuccess || uploadResponse.data == null) {
        debugPrint('❌ Error en Paso 1. Cancelando flujo.');

        final String apiErrorMessage =
            uploadResponse.error?.message ?? 'Error al subir fotos (Paso 1)';

        _uploadState = _uploadState.copyWith(
          status: UploadStatus.failed,
          errorMessage: apiErrorMessage,
        );
        _errorHandled = false;
        await _saveState();
        notifyListeners();
        await AlertService.playAlert(isSuccess: false);

        return;
      }

      debugPrint('✅ Paso 1 completado. Fotos subidas.');

      // ⭐ Ejecutar callback de medidas calculadas
      onMeasuresCalculated?.call();

      // --- PASO 2: Obtener Recomendaciones (GPT) ---
      debugPrint('⚙️ Iniciando Paso 2: Solicitando recomendaciones (GPT)...');
      _uploadState = _uploadState.copyWith(status: UploadStatus.processing);
      await _saveState();
      notifyListeners();

      final dynamic resultado = uploadResponse.data!['resultado'];
      if (resultado == null || resultado is! Map<String, dynamic>) {
        throw Exception('Respuesta de análisis (Paso 1) no tiene "resultado"');
      }

      final double porcentajeGrasa = (resultado['prcgrasa'] as num).toDouble();

      gptResponse = await ApiService.authenticatedRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint: "gpt/consultar",
        method: "POST",
        body: {
          "edad": usuario.edad,
          "peso": usuario.peso,
          "altura": usuario.altura,
          "porcentajeGrasa": porcentajeGrasa
        },
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(minutes: 5));

      if (!gptResponse.isSuccess || gptResponse.data == null) {
        throw Exception(
          gptResponse.error?.message ??
              'Error al generar recomendaciones (Paso 2)',
        );
      }

      debugPrint('✅ Paso 2 completado. Recomendaciones recibidas.');

      // ✅ --- PASO 3: Actualizar PlanProvider en lugar de Hive ---
      debugPrint('💾 Iniciando Paso 3: Actualizando en el back...');

      if (gptResponse.data == null) {
        throw Exception("Los datos de GPT llegaron nulos (Paso 3)");
      }

      Map<String, dynamic>? planData =
          _convertDataToUpdatePlan(gptResponse.data!["reply"]);

      if (planData == null || planData.isEmpty) {
        throw Exception(
            "No se pudo convertir el plan para actualizar (Paso 3)");
      }

      final now = DateTime.now();
      planData['fechaInicio'] = now.toIso8601String().split('T').first;
      planData['fechaFin'] =
          DateTime(now.year, now.month, now.day, 23, 59, 59, 999)
              .toIso8601String();
      registerResponse =
          await ApiService.authenticatedRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint: "planes-avance/${usuario.id}",
        method: "POST",
        body: planData,
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(minutes: 1));

      if (!registerResponse.isSuccess || registerResponse.data == null) {
        throw Exception(
          registerResponse.error?.message ??
              'Error al registrar plan en el back (Paso 3)',
        );
      }

      final PlanResponse planDesdeApi =
          PlanResponse.fromJson(gptResponse.data!);

      planProvider.setPlan(planDesdeApi);

      debugPrint('🎉 ¡Plan actualizado exitosamente en PlanProvider!');

      await progressProvider.loadInitialData();
      await PictureRepository.getPicturesHistorial(authService: authService);
      await AlertService.playAlert();
      // --- PASO 4: Combinar Resultados y Finalizar ---
      debugPrint('🎉 Flujo completado. Combinando resultados.');

      final Map<String, dynamic> combinedResults = {
        'analysis': uploadResponse.data,
        'recommendations': gptResponse.data,
      };

      _uploadState = _uploadState.copyWith(
        status: UploadStatus.completed,
        latestResults: combinedResults,
        errorMessage: null,
      );
      await _saveState();
      notifyListeners();

      _onCompleteCallback?.call();
      _onCompleteCallback = null;
    } catch (e, stacktrace) {
      await AlertService.playAlert(isSuccess: false);

      debugPrint('❌ Error en el flujo de upload/GPT: $e\n$stacktrace');

      final step = (uploadResponse == null || !uploadResponse.isSuccess)
          ? 1
          : (gptResponse == null || !gptResponse.isSuccess)
              ? 2
              : 3;

      _uploadState = _uploadState.copyWith(
        status: UploadStatus.failed,
        errorMessage: 'Error en Paso $step: ${e.toString()}',
      );
      _errorHandled = false;
      await _saveState();
      notifyListeners();
    }
  }

  Map<String, dynamic>? _convertDataToUpdatePlan(
      Map<String, dynamic> planData) {
    final Map<String, dynamic> modifiedJson =
        Map<String, dynamic>.from(planData);

    // --- TRANSFORMACIÓN 1: Pasos Diarios (Root) ---
    // Convertimos el int a String.
    // Usamos .toString() que convierte 10000 en "10000"
    if (modifiedJson.containsKey('pasosDiarios')) {
      modifiedJson['pasosDiarios'] = modifiedJson['pasosDiarios'].toString();
    }

    // --- TRANSFORMACIÓN 2: Plan Nutricional (diaSemana) ---
    if (modifiedJson.containsKey('planNutricional')) {
      // Copiamos el mapa interno
      final planNutricional =
          Map<String, dynamic>.from(modifiedJson['planNutricional']);

      if (planNutricional.containsKey('comidaPlan')) {
        final List<dynamic> listaComidas = planNutricional['comidaPlan'];

        // Recreamos la lista modificando cada elemento
        planNutricional['comidaPlan'] = listaComidas.map((item) {
          final Map<String, dynamic> comida = Map<String, dynamic>.from(item);

          // Convertimos la lista [1, 4, 7] al String "[1, 4, 7]"
          if (comida['diaSemana'] is List) {
            comida['diaSemana'] = comida['diaSemana'].toString();
          }
          return comida;
        }).toList();
      }
      // Asignamos el mapa modificado al json principal
      modifiedJson['planNutricional'] = planNutricional;
    }

    // --- TRANSFORMACIÓN 3: Plan Deportivo (diaSemana y pasosDiarios interno) ---
    if (modifiedJson.containsKey('planDeportivo')) {
      final planDeportivo =
          Map<String, dynamic>.from(modifiedJson['planDeportivo']);

      // Opcional: Si también quieres convertir los pasos dentro del plan deportivo
      if (planDeportivo.containsKey('pasosDiarios')) {
        planDeportivo['pasosDiarios'] =
            planDeportivo['pasosDiarios'].toString();
      }

      if (planDeportivo.containsKey('planRutinas')) {
        final List<dynamic> listaRutinas = planDeportivo['planRutinas'];

        planDeportivo['planRutinas'] = listaRutinas.map((item) {
          final Map<String, dynamic> rutina = Map<String, dynamic>.from(item);

          // Convertimos la lista [1, 4] al String "[1, 4]"
          if (rutina['diaSemana'] is List) {
            rutina['diaSemana'] = rutina['diaSemana'].toString();
          }
          return rutina;
        }).toList();
      }
      modifiedJson['planDeportivo'] = planDeportivo;
    }
    return modifiedJson;
  }

  Future testUpload() async {
    final Map<String, dynamic> modifiedJson = {
      "fechaInicio": "2025-12-17",
      "fechaFin": "2026-02-17",
      "descripcion": "Plan para perder grasa y ganar músculo",
      "calMantenimiento": 2548,
      "pasosDiarios": 10000,
      "planNutricional": {
        "calMantenimiento": 2548,
        "cantComidas": 5,
        "comidaPlan": [
          {
            "descripcion": "Comida1",
            "diaSemana": [1, 4, 7],
            "ordenComida": 1,
            "horaComida": "08:00:00",
            "comidas": [
              {
                "descripcion": "Desayuno Energético",
                "alimentos": [
                  {
                    "descripcion": "Huevos",
                    "unidad": "gramos",
                    "cantidad": 100,
                    "cantidadComida": 200,
                    "cal": 286,
                    "prot": 24,
                    "grasas": 20,
                    "carb": 1
                  },
                  {
                    "descripcion": "Avena",
                    "unidad": "gramos",
                    "cantidad": 50,
                    "cantidadComida": 100,
                    "cal": 194,
                    "prot": 6,
                    "grasas": 3,
                    "carb": 33
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Comida2",
            "diaSemana": [1, 4, 7],
            "ordenComida": 2,
            "horaComida": "12:00:00",
            "comidas": [
              {
                "descripcion": "Almuerzo",
                "alimentos": [
                  {
                    "descripcion": "Pollo a la plancha",
                    "unidad": "gramos",
                    "cantidad": 150,
                    "cantidadComida": 300,
                    "cal": 330,
                    "prot": 63,
                    "grasas": 7,
                    "carb": 0
                  },
                  {
                    "descripcion": "Ensalada mixta",
                    "unidad": "gramos",
                    "cantidad": 200,
                    "cantidadComida": 200,
                    "cal": 70,
                    "prot": 3,
                    "grasas": 0,
                    "carb": 15
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Comida3",
            "diaSemana": [2, 5],
            "ordenComida": 3,
            "horaComida": "15:00:00",
            "comidas": [
              {
                "descripcion": "Merienda",
                "alimentos": [
                  {
                    "descripcion": "Yogur griego",
                    "unidad": "gramos",
                    "cantidad": 150,
                    "cantidadComida": 150,
                    "cal": 150,
                    "prot": 14,
                    "grasas": 6,
                    "carb": 9
                  },
                  {
                    "descripcion": "Fruta",
                    "unidad": "gramos",
                    "cantidad": 100,
                    "cantidadComida": 100,
                    "cal": 52,
                    "prot": 1,
                    "grasas": 0,
                    "carb": 14
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Comida4",
            "diaSemana": [3, 6],
            "ordenComida": 4,
            "horaComida": "19:00:00",
            "comidas": [
              {
                "descripcion": "Cena",
                "alimentos": [
                  {
                    "descripcion": "Pescado a la plancha",
                    "unidad": "gramos",
                    "cantidad": 150,
                    "cantidadComida": 300,
                    "cal": 267,
                    "prot": 49,
                    "grasas": 9,
                    "carb": 0
                  },
                  {
                    "descripcion": "Brócoli al vapor",
                    "unidad": "gramos",
                    "cantidad": 200,
                    "cantidadComida": 200,
                    "cal": 70,
                    "prot": 5,
                    "grasas": 1,
                    "carb": 14
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Comida5",
            "diaSemana": [2, 3, 5, 6],
            "ordenComida": 5,
            "horaComida": "21:00:00",
            "comidas": [
              {
                "descripcion": "Snack Nocturno",
                "alimentos": [
                  {
                    "descripcion": "Frutos secos",
                    "unidad": "gramos",
                    "cantidad": 30,
                    "cantidadComida": 30,
                    "cal": 180,
                    "prot": 6,
                    "grasas": 15,
                    "carb": 6
                  }
                ]
              }
            ]
          }
        ]
      },
      "planDeportivo": {
        "pasosDiarios": 10000,
        "vecesSem": 4,
        "seriesTot": 6,
        "planRutinas": [
          {
            "descripcion": "Dia 1",
            "diaSemana": [1, 4],
            "ordenSemana": 1,
            "horaEntrenamiento": "18:00:00",
            "ejercicioPlan": [
              {
                "descripcion": "Dia de empuje",
                "cantSeries": 6,
                "cantEjercicios": 5,
                "ejercicios": [
                  {
                    "nombreEj": "Press banca",
                    "cantSeries": 3,
                    "ordenEjercicio": 1
                  },
                  {
                    "nombreEj": "Press militar",
                    "cantSeries": 3,
                    "ordenEjercicio": 2
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Dia 2",
            "diaSemana": [2, 5],
            "ordenSemana": 2,
            "horaEntrenamiento": "18:00:00",
            "ejercicioPlan": [
              {
                "descripcion": "Dia de tirón",
                "cantSeries": 6,
                "cantEjercicios": 5,
                "ejercicios": [
                  {
                    "nombreEj": "Dominadas",
                    "cantSeries": 3,
                    "ordenEjercicio": 1
                  },
                  {
                    "nombreEj": "Remo con barra",
                    "cantSeries": 3,
                    "ordenEjercicio": 2
                  }
                ]
              }
            ]
          },
          {
            "descripcion": "Dia 3",
            "diaSemana": [3, 6],
            "ordenSemana": 3,
            "horaEntrenamiento": "18:00:00",
            "ejercicioPlan": [
              {
                "descripcion": "Dia de piernas",
                "cantSeries": 6,
                "cantEjercicios": 4,
                "ejercicios": [
                  {
                    "nombreEj": "Sentadillas",
                    "cantSeries": 3,
                    "ordenEjercicio": 1
                  },
                  {
                    "nombreEj": "Peso muerto",
                    "cantSeries": 3,
                    "ordenEjercicio": 2
                  }
                ]
              }
            ]
          }
        ]
      }
    };

    // --- TRANSFORMACIÓN 1: Pasos Diarios (Root) ---
    // Convertimos el int a String.
    // Usamos .toString() que convierte 10000 en "10000"
    if (modifiedJson.containsKey('pasosDiarios')) {
      modifiedJson['pasosDiarios'] = modifiedJson['pasosDiarios'].toString();
    }

    // --- TRANSFORMACIÓN 2: Plan Nutricional (diaSemana) ---
    if (modifiedJson.containsKey('planNutricional')) {
      // Copiamos el mapa interno
      final planNutricional =
          Map<String, dynamic>.from(modifiedJson['planNutricional']);

      if (planNutricional.containsKey('comidaPlan')) {
        final List<dynamic> listaComidas = planNutricional['comidaPlan'];

        // Recreamos la lista modificando cada elemento
        planNutricional['comidaPlan'] = listaComidas.map((item) {
          final Map<String, dynamic> comida = Map<String, dynamic>.from(item);

          // Convertimos la lista [1, 4, 7] al String "[1, 4, 7]"
          if (comida['diaSemana'] is List) {
            comida['diaSemana'] = comida['diaSemana'].toString();
          }
          return comida;
        }).toList();
      }
      // Asignamos el mapa modificado al json principal
      modifiedJson['planNutricional'] = planNutricional;

      print("modifiedJson plan nutricional: $modifiedJson");

      if (modifiedJson == null || modifiedJson.isEmpty) {
        throw Exception(
            "No se pudo convertir el plan para actualizar (Paso 3)");
      }

      // --- TRANSFORMACIÓN 3: Plan Deportivo (diaSemana y pasosDiarios interno) ---
      if (modifiedJson.containsKey('planDeportivo')) {
        final planDeportivo =
            Map<String, dynamic>.from(modifiedJson['planDeportivo']);

        // Opcional: Si también quieres convertir los pasos dentro del plan deportivo
        if (planDeportivo.containsKey('pasosDiarios')) {
          planDeportivo['pasosDiarios'] =
              planDeportivo['pasosDiarios'].toString();
        }

        if (planDeportivo.containsKey('planRutinas')) {
          final List<dynamic> listaRutinas = planDeportivo['planRutinas'];

          planDeportivo['planRutinas'] = listaRutinas.map((item) {
            final Map<String, dynamic> rutina = Map<String, dynamic>.from(item);

            // Convertimos la lista [1, 4] al String "[1, 4]"
            if (rutina['diaSemana'] is List) {
              rutina['diaSemana'] = rutina['diaSemana'].toString();
            }
            return rutina;
          }).toList();
        }
        modifiedJson['planDeportivo'] = planDeportivo;
      }

      Usuario usuario = authService.user!;

      ApiResponse registerResponse =
          await ApiService.authenticatedRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint: "planes-avance/${usuario.id}",
        method: "POST",
        body: modifiedJson,
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(seconds: 15));

      if (!registerResponse.isSuccess || registerResponse.data == null) {
        throw Exception(
          registerResponse.error?.message ??
              'Error al registrar plan en el back (Paso 3)',
        );
      }
    }
    debugPrint('🎉 ¡Plan actualizado exitosamente en el back!');
  }

  String? consumeError() {
    if (_errorHandled) {
      return null;
    }

    _errorHandled = true;
    return _uploadState.errorMessage;
  }

  Future<void> _startPolling() async {
    if (_currentTaskId == null) return;

    _pollingTimer?.cancel();

    debugPrint('🔄 Iniciando polling para task: $_currentTaskId');

    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      await _checkTaskStatus();
    });

    await _checkTaskStatus();
  }

  Future<void> _checkTaskStatus() async {
    if (_currentTaskId == null) return;

    try {
      debugPrint('📡 Verificando estado de task: $_currentTaskId');

      final statusResponse =
          await ApiService.authenticatedRequest<Map<String, dynamic>>(
        authService: authService,
        endpoint: 'body-tracking/tasks/$_currentTaskId/status',
        method: 'GET',
        fromJson: (json) => json as Map<String, dynamic>,
      ).timeout(const Duration(seconds: 30));

      if (!statusResponse.isSuccess || statusResponse.data == null) {
        debugPrint('⚠️ Error al verificar estado');
        return;
      }

      final taskStatus = statusResponse.data!['status'] as String;
      debugPrint('📊 Task status: $taskStatus');

      if (taskStatus == 'completed') {
        _pollingTimer?.cancel();

        final results = statusResponse.data!['results'] as Map<String, dynamic>;

        _uploadState = _uploadState.copyWith(
          status: UploadStatus.completed,
          latestResults: results,
          errorMessage: null,
        );
        await _saveState();
        notifyListeners();

        _currentTaskId = null;
        debugPrint('✅ Análisis completado exitosamente');
      } else if (taskStatus == 'failed') {
        _pollingTimer?.cancel();

        _uploadState = _uploadState.copyWith(
          status: UploadStatus.failed,
          errorMessage: statusResponse.data!['error'] ?? 'Error desconocido',
        );
        await _saveState();
        notifyListeners();

        _currentTaskId = null;
        debugPrint('❌ Análisis falló');
      } else if (taskStatus == 'processing') {
        debugPrint('⏳ Aún procesando...');
      }
    } catch (e) {
      debugPrint('❌ Error en polling: $e');
    }
  }

  Future<void> _retryUpload() async {
    if (_uploadState.frontalImagePath != null &&
        _uploadState.lateralImagePath != null) {
      await startUpload(
        frontalImagePath: _uploadState.frontalImagePath!,
        lateralImagePath: _uploadState.lateralImagePath!,
      );
    }
  }

  Future<void> retryUpload() async {
    _errorHandled = true;
    await _retryUpload();
  }

  Future<void> markAsViewed() async {
    if (_uploadState.hasCompleted) {
      _uploadState = PhotoUploadState(
        status: UploadStatus.idle,
        previousResults: _uploadState.latestResults,
      );
      await _saveState();
      notifyListeners();
    }
  }

  Future<void> clearState() async {
    _uploadState = PhotoUploadState(status: UploadStatus.idle);
    await _storage.delete(key: _uploadStateKey);
    notifyListeners();
  }

  Map<String, dynamic>? get latestResults => _uploadState.latestResults;
  Map<String, dynamic>? get previousResults => _uploadState.previousResults;

  Map<String, dynamic>? get displayData {
    if (_uploadState.latestResults != null) {
      return _uploadState.latestResults;
    }
    return _uploadState.previousResults;
  }

  bool get isUploading => _uploadState.status == UploadStatus.uploading;
  bool get isProcessing => _uploadState.status == UploadStatus.processing;
  bool get hasCompleted => _uploadState.status == UploadStatus.completed;
  bool get hasFailed => _uploadState.status == UploadStatus.failed;
  bool get isIdle => _uploadState.status == UploadStatus.idle;
  bool get hasPreviousData => _uploadState.hasPreviousData;
}
