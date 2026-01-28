// lib/providers/progress_provider.dart

import 'package:adipix/models/Progress.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../repositories/progress_repository.dart';

class ProgressProvider extends ChangeNotifier {
  final AuthService authService;

  ProgressProvider({required this.authService});

  // ============== ESTADO ==============
  bool _isLoading = false;
  bool _isLoadingWeight = false;
  bool _isLoadingBodyFat = false;
  String? _error;

  bool get isLoading => _isLoading;
  bool get isLoadingWeight => _isLoadingWeight;
  bool get isLoadingBodyFat => _isLoadingBodyFat;
  String? get error => _error;

  // ============== DATOS RAW ==============
  List<ProgressMetric> _weightMetrics = [];
  List<ProgressMetric> _bodyFatMetrics = [];

  List<ProgressMetric> get weightMetrics => _weightMetrics;
  List<ProgressMetric> get bodyFatMetrics => _bodyFatMetrics;

  // ============== FILTROS ==============
  ProgressFilter _weightFilter = ProgressFilter(periodo: 'mensual');
  ProgressFilter _bodyFatFilter = ProgressFilter(periodo: 'mensual');

  ProgressFilter get weightFilter => _weightFilter;
  ProgressFilter get bodyFatFilter => _bodyFatFilter;

  // ============== DATOS FORMATEADOS PARA GRÁFICOS ==============
  /// Convierte las métricas de peso a formato para gráficos
  List<ChartDataPoint> get weightChartData {
    // Pasa el filtro de PESO
    return _convertToChartData(_weightMetrics, _weightFilter);
  }

  List<ChartDataPoint> get bodyFatChartData {
    // Pasa el filtro de GRASA
    return _convertToChartData(_bodyFatMetrics, _bodyFatFilter);
  }

  /// Verifica si hay datos de peso
  bool get hasWeightData => _weightMetrics.isNotEmpty;

  /// Verifica si hay datos de grasa corporal
  bool get hasBodyFatData => _bodyFatMetrics.isNotEmpty;

  /// Obtiene el valor actual de peso (último registro)
  double? get currentWeight {
    if (_weightMetrics.isEmpty) return null;
    return _weightMetrics.last.valor;
  }

  /// Obtiene el valor actual de grasa corporal (último registro)
  double? get currentBodyFat {
    if (_bodyFatMetrics.isEmpty) return null;
    return _bodyFatMetrics.last.valor;
  }

  /// Obtiene la unidad de medida para peso
  String get weightUnit {
    return _weightFilter.unidad ?? 'kg';
  }

  /// Obtiene la etiqueta del eje Y para peso
  String get weightYAxisLabel => weightUnit;

  /// Obtiene la etiqueta del eje Y para grasa corporal
  String get bodyFatYAxisLabel => '% kg';

  // ============== MÉTODOS AUXILIARES ==============

  /// Convierte métricas a puntos de datos para el gráfico
  // DESPUÉS (el código corregido para agrupar y promediar)
  List<ChartDataPoint> _convertToChartData(
      List<ProgressMetric> metrics, ProgressFilter filter) {
    // <-- AÑADE EL FILTRO
    if (metrics.isEmpty) return [];

    final Map<String, List<double>> groupedData = {};

    for (final metric in metrics) {
      // Pasa el período del filtro a la función de formato
      final label =
          _formatDateLabel(metric.fecha, filter.periodo); // <-- MODIFICA AQUÍ

      if (!groupedData.containsKey(label)) {
        groupedData[label] = [];
      }
      groupedData[label]!.add(metric.valor);
    }

    final List<ChartDataPoint> chartData = [];
    final uniqueDates = metrics.map((m) => m.fecha).toSet().toList();
    uniqueDates.sort((a, b) => a.compareTo(b));

    final orderedLabels = uniqueDates
        // Pasa el período del filtro aquí también
        .map((date) =>
            _formatDateLabel(date, filter.periodo)) // <-- MODIFICA AQUÍ
        .toSet()
        .toList();

    for (final label in orderedLabels) {
      final values = groupedData[label]!;
      final double average = values.reduce((a, b) => a + b) / values.length;

      chartData.add(ChartDataPoint(
        label: label,
        value: average,
      ));
    }
    return chartData;
  }

// Asegúrate de que tu función _formatDateLabel también esté presente y correcta,
// es crucial para agrupar por mes.
// Debería ser algo como esto:
  // lib/providers/progress_provider.dart

  String _formatDateLabel(DateTime date, String? periodo) {
    // Si el período es nulo, usa 'mensual' por defecto
    final String p = periodo ?? 'mensual';

    switch (p) {
      // --- INICIO DE LA MODIFICACIÓN ---
      case 'semanal':
        // 1. Obtener el mes (ej: "OCT")
        final monthAbbr = DateFormat('MMM', 'es').format(date).toUpperCase();

        // 2. Calcular la semana del mes
        // (Días 1-7 = Sem. 1, Días 8-14 = Sem. 2, etc.)
        final dayOfMonth = date.day;
        final weekOfMonth = ((dayOfMonth - 1) / 7).floor() + 1;

        // 3. Devolver el formato "MES - Sem. X"
        return '$monthAbbr - Sem. $weekOfMonth';
      // --- FIN DE LA MODIFICACIÓN ---

      case 'anual':
        // Devuelve solo el año (ej: 2025)
        return DateFormat('yyyy', 'es').format(date);

      case 'mensual':
      default:
        // Esta era tu lógica original
        return DateFormat('MMM', 'es').format(date).toUpperCase();
    }
  }

  /// Calcula el rango del eje Y para un conjunto de datos
  ChartYAxisRange calculateYAxisRange(
      List<ChartDataPoint> data, double currentValue) {
    if (data.isEmpty) {
      return ChartYAxisRange(min: 0, max: 100);
    }

    final values = data.map((d) => d.value).toList();
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);

    // Agregar padding para que los puntos no toquen los bordes
    final padding = (maxValue - minValue) * 0.1;

    return ChartYAxisRange(
      min: minValue - padding - 5,
      max: maxValue + padding + 5,
    );
  }

  void clearData() {
    _weightMetrics = [];
    _bodyFatMetrics = [];
    _weightFilter = ProgressFilter(periodo: 'mensual');
    _bodyFatFilter = ProgressFilter(periodo: 'mensual');
    _error = null;
    _isLoading = false;
    _isLoadingWeight = false;
    _isLoadingBodyFat = false;
    notifyListeners();
    debugPrint('🧹 ProgressProvider: Datos limpiados.');
  }

  // ============== CARGA DE DATOS ==============

  /// Carga inicial de datos (ambas métricas)
  Future<void> loadInitialData() async {
    print("hola probando");
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await ProgressRepository.getProgressMetrics(
        authService: authService,
        filter: ProgressFilter(periodo: 'mensual'),
      );
      print("cargando servicio");
      if (response.isSuccess && response.data != null) {
        _weightMetrics = response.data!.peso;
        _bodyFatMetrics = response.data!.grasaCorporal;
        _error = null;
      } else {
        _error = response.error?.message ?? 'Error al cargar datos';
        debugPrint('❌ Error cargando métricas: $_error');
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
      debugPrint('❌ Exception: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Recarga todos los datos
  Future<void> refreshAllData() async {
    await loadInitialData();
  }

  // ============== FILTROS ==============

  /// Aplica filtro para peso
  Future<void> applyWeightFilter(ProgressFilter filter) async {
    _weightFilter = filter;
    await _loadWeightData();
  }

  /// Aplica filtro para grasa corporal
  Future<void> applyBodyFatFilter(ProgressFilter filter) async {
    _bodyFatFilter = filter;
    await _loadBodyFatData();
  }

  /// Restablece filtros a valores por defecto
  void resetFilters() {
    _weightFilter = ProgressFilter(periodo: 'mensual');
    _bodyFatFilter = ProgressFilter(periodo: 'mensual');
    loadInitialData();
  }

  // ============== CARGA INDIVIDUAL ==============

  /// Carga solo datos de peso
  Future<void> _loadWeightData() async {
    _isLoadingWeight = true;
    notifyListeners();

    try {
      final response = await ProgressRepository.getProgressMetrics(
        authService: authService,
        filter: _weightFilter,
      );

      if (response.isSuccess && response.data != null) {
        _weightMetrics = response.data!.peso;
        _error = null;
      } else {
        _error = response.error?.message ?? 'Error al cargar peso';
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
    } finally {
      _isLoadingWeight = false;
      notifyListeners();
    }
  }

  /// Carga solo datos de grasa corporal
  Future<void> _loadBodyFatData() async {
    _isLoadingBodyFat = true;
    notifyListeners();

    try {
      final response = await ProgressRepository.getProgressMetrics(
        authService: authService,
        filter: _bodyFatFilter,
      );

      if (response.isSuccess && response.data != null) {
        _bodyFatMetrics = response.data!.grasaCorporal;
        _error = null;
      } else {
        _error = response.error?.message ?? 'Error al cargar grasa corporal';
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
    } finally {
      _isLoadingBodyFat = false;
      notifyListeners();
    }
  }

  // ============== REGISTRO DE DATOS ==============

  /// Registra un nuevo peso
  Future<bool> registerWeight({
    required double peso,
    required String unidad,
    DateTime? fecha,
  }) async {
    try {
      final response = await ProgressRepository.registerWeight(
        authService: authService,
        peso: peso,
        unidad: unidad,
        fecha: fecha,
      );

      if (response.isSuccess) {
        await _loadWeightData();
        return true;
      } else {
        _error = response.error?.message ?? 'Error al registrar peso';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
      notifyListeners();
      return false;
    }
  }

  /// Registra nueva grasa corporal
  Future<bool> registerBodyFat({
    required double grasaCorporal,
    DateTime? fecha,
  }) async {
    try {
      final response = await ProgressRepository.registerBodyFat(
        authService: authService,
        grasaCorporal: grasaCorporal,
        fecha: fecha,
      );

      if (response.isSuccess) {
        await _loadBodyFatData();
        return true;
      } else {
        _error = response.error?.message ?? 'Error al registrar grasa corporal';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
      notifyListeners();
      return false;
    }
  }

  /// Elimina una métrica
  Future<bool> deleteMetric({
    required int metricId,
    required String tipo,
  }) async {
    try {
      final response = await ProgressRepository.deleteMetric(
        authService: authService,
        metricId: metricId,
        tipo: tipo,
      );

      if (response.isSuccess) {
        if (tipo == 'peso') {
          await _loadWeightData();
        } else {
          await _loadBodyFatData();
        }
        return true;
      } else {
        _error = response.error?.message ?? 'Error al eliminar métrica';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Error inesperado: $e';
      notifyListeners();
      return false;
    }
  }

  /// Limpia el error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}

// ============== CLASES AUXILIARES ==============

/// Representa un punto de datos para el gráfico
class ChartDataPoint {
  final String label;
  final double value;

  ChartDataPoint({required this.label, required this.value});
}

/// Representa el rango del eje Y del gráfico
class ChartYAxisRange {
  final double min;
  final double max;

  ChartYAxisRange({required this.min, required this.max});
}
