// lib/repositories/progress_repository.dart

import 'package:adipix/models/Progress.dart';
import 'package:intl/intl.dart';
import 'package:ntp/ntp.dart';

import '../providers/auth_provider.dart';
import '../services/api_service.dart';

class ProgressRepository {
  /// Obtiene las métricas de progreso (peso y grasa corporal)
  static Future<ApiResponse<ProgressResponse>> getProgressMetrics({
    required AuthService authService,
    ProgressFilter? filter,
  }) async {
    DateTime inicio = filter?.fechaInicio ??
        (await NTP.now()).toLocal().subtract(const Duration(days: 365 * 5));
    DateTime fin = filter?.fechaFin ?? await NTP.now();
    String inicioParse = DateFormat('yyyy-MM-dd').format(inicio);
    String finParse = DateFormat('yyyy-MM-dd').format(fin);

    return await ApiService.authenticatedRequest<ProgressResponse>(
      authService: authService,
      endpoint: "grafico-avance/${authService.user!.id}/$inicioParse/$finParse",
      method: 'GET',
      queryParameters: filter?.toQueryParameters(),

      // --- INICIO DE LA CORRECCIÓN ---
      // 'json' es el campo 'data' de la respuesta, que sabemos es un List<dynamic>
      fromJson: (json) {
        // 1. Aseguramos que 'json' es la lista que esperamos
        final List<dynamic> records = json as List<dynamic>;

        final List<ProgressMetric> pesoMetrics = [];
        final List<ProgressMetric> grasaMetrics = [];

        // 2. Usamos un contador porque tu modelo ProgressMetric requiere un ID,
        //    pero esta API no parece proveerlo por cada métrica individual.
        int idCounter = 0;

        // 3. Iteramos la lista de la API y la separamos en las dos
        //    listas que tu modelo ProgressMetric entiende.
        for (final item in records) {
          final Map<String, dynamic> recordMap = item as Map<String, dynamic>;

          final fecha = DateTime.parse(recordMap['fechaRealizada'] as String);

          // Crear métrica de Peso
          if (recordMap.containsKey('peso') && recordMap['peso'] != null) {
            pesoMetrics.add(ProgressMetric(
              id: idCounter++, // ID inventado
              tipo: 'peso',
              valor: (recordMap['peso'] as num).toDouble(),
              fecha: fecha,
              unidad: null, // La API no especifica unidad aquí
            ));
          }

          // Crear métrica de Grasa Corporal
          if (recordMap.containsKey('prcgrasa') &&
              recordMap['prcgrasa'] != null) {
            grasaMetrics.add(ProgressMetric(
              id: idCounter++, // ID inventado
              tipo: 'grasa_corporal',
              valor: double.parse(recordMap['prcgrasa']),
              fecha: fecha,
              unidad: '%', // Asumimos que el porcentaje de grasa siempre es %
            ));
          }
        }

        // 4. Construimos el objeto ProgressResponse que el Provider espera.
        return ProgressResponse(
          peso: pesoMetrics,
          grasaCorporal: grasaMetrics,
          fechaInicio: inicio,
          fechaFin: fin,
        );
      },
      // --- FIN DE LA CORRECCIÓN ---
    );
  }

  /// Registra una nueva métrica de peso
  static Future<ApiResponse<ProgressMetric>> registerWeight({
    required AuthService authService,
    required double peso,
    required String unidad, // 'kg' o 'lbs'
    DateTime? fecha,
  }) async {
    return await ApiService.authenticatedRequest<ProgressMetric>(
      authService: authService,
      endpoint: 'progress/peso',
      method: 'POST',
      body: {
        'peso': peso,
        'unidad': unidad,
        if (fecha != null) 'fecha': fecha.toIso8601String().split('T')[0],
      },
      fromJson: (json) => ProgressMetric.fromJson(json),
    );
  }

  /// Registra una nueva métrica de grasa corporal
  static Future<ApiResponse<ProgressMetric>> registerBodyFat({
    required AuthService authService,
    required double grasaCorporal,
    DateTime? fecha,
  }) async {
    return await ApiService.authenticatedRequest<ProgressMetric>(
      authService: authService,
      endpoint: 'progress/grasa-corporal',
      method: 'POST',
      body: {
        'grasa_corporal': grasaCorporal,
        if (fecha != null) 'fecha': fecha.toIso8601String().split('T')[0],
      },
      fromJson: (json) => ProgressMetric.fromJson(json),
    );
  }

  /// Elimina una métrica específica
  static Future<ApiResponse<void>> deleteMetric({
    required AuthService authService,
    required int metricId,
    required String tipo, // 'peso' o 'grasa_corporal'
  }) async {
    return await ApiService.authenticatedRequest<void>(
      authService: authService,
      endpoint: 'progress/$tipo/$metricId',
      method: 'DELETE',
    );
  }

  /// Obtiene el historial de fotos (ya lo tienes)
  static Future<ApiResponse<dynamic>> getPicturesHistorial({
    required AuthService authService,
  }) async {
    return await ApiService.authenticatedRequest(
      authService: authService,
      endpoint: 'progress/pictures',
      method: 'GET',
    );
  }
}
