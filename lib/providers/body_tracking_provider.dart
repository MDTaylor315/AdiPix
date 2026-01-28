import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/providers/photo_upload_provider.dart';
import 'package:adipix/repositories/picture_repository.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:provider/provider.dart';

enum BodyTrackingStep {
  initial,
  takeFrontal,
  takeLateral,
  summary,
}

enum UploadPhase {
  idle,
  calculatingMeasures,
  creatingRoutine,
  completed,
}

class BodyTrackingProvider with ChangeNotifier {
  final AuthService authService;

  BodyTrackingProvider({required this.authService}) {
    _initialize();
  }

  // --- ESTADO PRIVADO ---
  BodyTrackingStep _currentStep = BodyTrackingStep.initial;
  String? _frontalImagePath;
  String? _lateralImagePath;
  bool _isFrontalPhotoValid = true;
  bool _isLateralPhotoValid = true;
  bool _isRetakeFlow = false;
  List<CameraDescription> cameras = [];
  bool _isFirstSession = false;
  UploadPhase _uploadPhase = UploadPhase.idle;

  // --- GETTERS PÚBLICOS ---
  BodyTrackingStep get currentStep => _currentStep;
  String? get frontalImagePath => _frontalImagePath;
  String? get lateralImagePath => _lateralImagePath;
  bool get isFrontalPhotoValid => _isFrontalPhotoValid;
  bool get isLateralPhotoValid => _isLateralPhotoValid;
  bool get canSaveChanges => _isFrontalPhotoValid && _isLateralPhotoValid;
  bool get isRetakeFlow => _isRetakeFlow;
  bool get isFirstSession => _isFirstSession;
  UploadPhase get uploadPhase => _uploadPhase;
  bool get isUploading =>
      _uploadPhase != UploadPhase.idle && _uploadPhase != UploadPhase.completed;

  bool get shouldShowBackButton {
    switch (_currentStep) {
      case BodyTrackingStep.initial:
        return !_isFirstSession;
      case BodyTrackingStep.takeFrontal:
      case BodyTrackingStep.takeLateral:
        return true;
      case BodyTrackingStep.summary:
        return _isRetakeFlow || !_isFirstSession;
    }
  }

  CameraDescription? get currentCamera {
    if (cameras.isEmpty) return null;
    return cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );
  }

  void clearData() {
    _resetState(); // Reutiliza tu lógica existente
    debugPrint('🧹 BodyTrackingProvider: Datos limpiados.');
  }

  void _initialize() {
    _isFirstSession = authService.user?.isFirstSession ?? false;
  }

  void _resetState() {
    _currentStep = BodyTrackingStep.initial;
    _frontalImagePath = null;
    _lateralImagePath = null;
    _isFrontalPhotoValid = true;
    _isLateralPhotoValid = true;
    _isRetakeFlow = false;
    notifyListeners();
  }

  Future<void> loadCameras() async {
    try {
      cameras = await availableCameras();
      debugPrint("📷 Cámaras disponibles: ${cameras.length}");
      for (var cam in cameras) {
        debugPrint("  - ${cam.name}: ${cam.lensDirection}");
      }
    } catch (e) {
      debugPrint("❌ Error al cargar cámaras: $e");
    }
    notifyListeners();
  }

  void nextStep() {
    if (_currentStep == BodyTrackingStep.initial) {
      _currentStep = BodyTrackingStep.takeFrontal;
    } else if (_currentStep == BodyTrackingStep.takeFrontal) {
      _currentStep = BodyTrackingStep.takeLateral;
    } else if (_currentStep == BodyTrackingStep.takeLateral) {
      _currentStep = BodyTrackingStep.summary;
    }
    notifyListeners();
  }

  void previousStep() {
    if (_currentStep == BodyTrackingStep.summary) {
      _currentStep = BodyTrackingStep.takeLateral;
      _lateralImagePath = null;
      _isLateralPhotoValid = true;
    } else if (_currentStep == BodyTrackingStep.takeLateral) {
      _currentStep = BodyTrackingStep.takeFrontal;
      _frontalImagePath = null;
      _isFrontalPhotoValid = true;
    } else if (_currentStep == BodyTrackingStep.takeFrontal) {
      _currentStep = BodyTrackingStep.initial;
    }
    notifyListeners();
  }

  void goToSummary() {
    _currentStep = BodyTrackingStep.summary;
    _isRetakeFlow = false;
    notifyListeners();
  }

  void _validatePhotos() {
    _isFrontalPhotoValid = true;
    _isLateralPhotoValid = true;
  }

  void retakeFrontalPhoto() {
    _currentStep = BodyTrackingStep.takeFrontal;
    _isRetakeFlow = true;
    notifyListeners();
  }

  void retakeLateralPhoto() {
    _currentStep = BodyTrackingStep.takeLateral;
    _isRetakeFlow = true;
    notifyListeners();
  }

  void savePictureAndAdvance(bool isFrontal, String imagePath) async {
    if (isFrontal) {
      _frontalImagePath = imagePath;
      if (_isRetakeFlow) {
        _isFrontalPhotoValid = true;
        await Future.delayed(const Duration(milliseconds: 300));
        _currentStep = BodyTrackingStep.summary;
        _isRetakeFlow = false;
      } else {
        await Future.delayed(const Duration(milliseconds: 300));
        nextStep();
      }
    } else {
      _lateralImagePath = imagePath;
      if (_isRetakeFlow) {
        _isLateralPhotoValid = true;
        await Future.delayed(const Duration(milliseconds: 300));
        _currentStep = BodyTrackingStep.summary;
        _isRetakeFlow = false;
      } else {
        _validatePhotos();
        await Future.delayed(const Duration(milliseconds: 300));
        nextStep();
      }
    }
    notifyListeners();
  }

  void resetPhotos() {
    _frontalImagePath = null;
    _lateralImagePath = null;
    _isFrontalPhotoValid = true;
    _isLateralPhotoValid = true;
    _isRetakeFlow = false;
    notifyListeners();
  }

  // ✅ MÉTODO ACTUALIZADO: Navega según resultado del upload
  Future<void> saveImagesAndExit(BuildContext context) async {
    if (!canSaveChanges) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes tomar ambas fotos antes de guardar'),
          backgroundColor: AppTheme.red,
        ),
      );
      return;
    }

    try {
      // ⭐ FASE 1: Calculando medidas
      _uploadPhase = UploadPhase.calculatingMeasures;
      notifyListeners();

      // Mostrar dialog bloqueante a nivel de root para cubrir toda la app
      showDialog(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (dialogContext) {
          // Exponemos este provider dentro del dialog para que el contenido
          // se reconstruya cuando cambie `uploadPhase`.
          return ChangeNotifierProvider.value(
            value: this,
            child: Consumer<BodyTrackingProvider>(
              builder: (c, bodyProvider, _) => WillPopScope(
                onWillPop: () async => false,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Colors.black.withOpacity(0.6),
                    child: Center(
                      child: Container(
                        width: 300,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 80,
                              height: 80,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.primaryColor
                                          .withOpacity(0.1),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 80,
                                    height: 80,
                                    child: CircularProgressIndicator(
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                          AppTheme.primaryColor),
                                      strokeWidth: 5,
                                    ),
                                  ),
                                  Icon(
                                    bodyProvider.uploadPhase ==
                                            UploadPhase.calculatingMeasures
                                        ? Icons.calculate
                                        : Icons.fitness_center,
                                    size: 40,
                                    color: AppTheme.primaryColor,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              bodyProvider.uploadPhase ==
                                      UploadPhase.calculatingMeasures
                                  ? 'Calculando medidas'
                                  : 'Creando rutina ideal',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              bodyProvider.uploadPhase ==
                                      UploadPhase.calculatingMeasures
                                  ? 'Analizando tus fotos para obtener medidas precisas...'
                                  : 'Preparando tu rutina personalizada basada en tus datos...',
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );

      final photoProvider = context.read<PhotoUploadProvider>();

      // ⭐ Espera a que termine TODA la operación
      await photoProvider.startUpload(
        frontalImagePath: _frontalImagePath!,
        lateralImagePath: _lateralImagePath!,
        onMeasuresCalculated: () {
          // ⭐ CALLBACK: Al terminar Paso 1 (medidas calculadas)
          debugPrint('✅ Medidas calculadas. Cambiando a creando rutina...');
          _uploadPhase = UploadPhase.creatingRoutine;
          notifyListeners();
        },
      );

      // ⭐ Verificar si el upload fue exitoso o falló
      if (photoProvider.hasFailed) {
        debugPrint('❌ Upload falló. Volviendo a ReminderScreen');
        _uploadPhase = UploadPhase.idle;
        notifyListeners();

        // Cerrar dialog antes de navegar
        try {
          if (Navigator.of(context, rootNavigator: true).canPop()) {
            Navigator.of(context, rootNavigator: true).pop();
          }
        } catch (_) {}

        if (context.mounted) {
          // Navegar a ReminderScreen (index 2) en AppShell
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/app_shell',
            (route) => route.isFirst,
            arguments: {'initialIndex': 2},
          );
        }
        return;
      }

      // ⭐ Pequeña espera antes de marcar como completado
      await Future.delayed(const Duration(milliseconds: 500));

      // Actualizar estado de primera sesión
      if (_isFirstSession) {
        await authService.updateFirstSession(false);
        debugPrint('✅ Primera sesión completada (flujo de fotos iniciado)');
      }

      _uploadPhase = UploadPhase.completed;
      notifyListeners();

      // ⭐ Actualizar historial de fotos después de crear la rutina
      try {
        debugPrint('🔄 Actualizando historial de fotos...');
        await PictureRepository.getPicturesHistorial(authService: authService);
        debugPrint('✅ Historial de fotos actualizado');
      } catch (e) {
        debugPrint('⚠️ Error al actualizar historial de fotos: $e');
      }

      // Resetear este provider
      _resetState();

      // Cerrar dialog antes de navegar
      try {
        if (Navigator.of(context, rootNavigator: true).canPop()) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      } catch (_) {}

      // ⭐ Upload exitoso: Navegar a StreakScreen (index 1) en AppShell
      if (context.mounted) {
        Navigator.of(context).pushNamedAndRemoveUntil(
          '/app_shell',
          (route) => route.isFirst,
          arguments: {'initialIndex': 1},
        );
      }
    } catch (e) {
      debugPrint('❌ Error al guardar imágenes: $e');
      _uploadPhase = UploadPhase.idle;
      notifyListeners();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al guardar: ${e.toString()}'),
            backgroundColor: AppTheme.red,
          ),
        );
      }
    }
  }
}
