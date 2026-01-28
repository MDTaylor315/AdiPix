// lib/screens/home_screen.dart

import 'package:adipix/models/Progress.dart';
import 'package:adipix/providers/progress_provider.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/views/main/streak_screen.dart';
import 'package:adipix/widgets/dropdown_menu_button.dart';
import 'package:adipix/widgets/widgets.dart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
// ... otros imports

class HomeScreen extends StatefulWidget {
  final Function(int) onTabChange;
  const HomeScreen({super.key, required this.onTabChange});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Cargar datos al iniciar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProgressProvider>().loadInitialData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<ProgressProvider>(
          builder: (context, progressProvider, child) {
            // Estado de carga inicial
            if (progressProvider.isLoading &&
                !progressProvider.hasWeightData &&
                !progressProvider.hasBodyFatData) {
              return const Center(child: CircularProgressIndicator());
            }

            // Estado de error
            if (progressProvider.error != null &&
                !progressProvider.hasWeightData) {
              return _buildErrorState(progressProvider);
            }

            // Contenido principal
            return RefreshIndicator(
              onRefresh: () => progressProvider.refreshAllData(),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                children: [
                  const SizedBox(height: 20),
                  buildHeader(context),
                  const SizedBox(height: 24),
                  _buildPlanButton(context),
                  const SizedBox(height: 30),

                  // --- INICIO: CAMBIO ---
                  // 1. Título y Botón de Filtro GLOBAL
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Métricas visuales",
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      OutlinedButton.icon(
                        // Llama al diálogo sin un MetricType
                        onPressed: () => _showFilterDialog(context),
                        icon: const Icon(Icons.tune,
                            size: 18, color: AppTheme.primaryColor),
                        label: const Text(
                          'Filtrar por',
                          style: TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                              color: AppTheme.greyBorder, width: 1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // --- FIN: CAMBIO ---

                  // Gráfico de PESO
                  _buildMetricChartSection(
                    context,
                    title: 'Peso',
                    data: progressProvider.weightChartData,
                    currentValue: progressProvider.currentWeight,
                    yAxisLabel: progressProvider.weightYAxisLabel,
                    isLoading: progressProvider.isLoadingWeight,
                    hasData: progressProvider.hasWeightData,
                    // metricType: MetricType.weight, // Ya no se necesita
                  ),
                  const SizedBox(height: 30),

                  // Gráfico de GRASA CORPORAL
                  _buildMetricChartSection(
                    context,
                    title: 'Grasa corporal',
                    data: progressProvider.bodyFatChartData,
                    currentValue: progressProvider.currentBodyFat,
                    yAxisLabel: progressProvider.bodyFatYAxisLabel,
                    isLoading: progressProvider.isLoadingBodyFat,
                    hasData: progressProvider.hasBodyFatData,
                    // metricType: MetricType.bodyFat, // Ya no se necesita
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ============== WIDGETS ==============

  Widget _buildErrorState(ProgressProvider provider) {
    // ... (Sin cambios)
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => provider.loadInitialData(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
            ),
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanButton(BuildContext context) {
    // ... (Sin cambios)
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          // Navegar al plan personalizado
          widget.onTabChange(1);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Revisar plan personalizado',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  /// Sección completa del gráfico con título y filtro
  Widget _buildMetricChartSection(
    BuildContext context, {
    required String title,
    required List<ChartDataPoint> data,
    required double? currentValue,
    required String yAxisLabel,
    required bool isLoading,
    required bool hasData,
    // --- CAMBIO: metricType ya no es necesario aquí ---
    // required MetricType metricType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // --- CAMBIO: Se eliminó el Row que contenía el título y el botón ---
        // Ahora solo mostramos el título. El botón y "Métricas visuales" son globales.
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 10),

        // Gráfico o estado vacío
        if (!hasData && !isLoading)
          _buildEmptyChart(title)
        else
          _buildChart(
            context,
            data: data,
            currentValue: currentValue ?? 0.0,
            yAxisLabel: yAxisLabel,
            isLoading: isLoading,
          ),
      ],
    );
  }

  /// Gráfico vacío
  Widget _buildEmptyChart(String title) {
    // ... (Sin cambios)
    return SizedBox(
      height: 200,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart, size: 60, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No hay datos de $title disponibles',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  /// Gráfico con datos
  Widget _buildChart(
    BuildContext context, {
    required List<ChartDataPoint> data,
    required double currentValue,
    required String yAxisLabel,
    required bool isLoading,
  }) {
    // ... (Sin cambios en esta función)
    if (data.isEmpty) {
      return const SizedBox(height: 200);
    }

    final progressProvider = context.read<ProgressProvider>();
    final yRange = progressProvider.calculateYAxisRange(data, currentValue);

    // Generar bandas sombreadas
    final shadeBands = List.generate(
      data.length,
      (i) => PlotBand(
        isVisible: true,
        start: i - 0.4,
        end: i + 0.4,
        color: Colors.grey[100]!,
      ),
    );

    // Línea de referencia horizontal
    final horizontalLine = [
      PlotBand(
        isVisible: true,
        start: currentValue,
        end: currentValue,
        borderColor: AppTheme.secondaryColor.withOpacity(0.8),
        borderWidth: 2,
        dashArray: const <double>[5, 5],
      ),
    ];

    return Stack(
      children: [
        SizedBox(
          height: 200,
          child: SfCartesianChart(
            plotAreaBorderWidth: 0,
            margin: const EdgeInsets.only(top: 20, right: 10, left: 10),
            trackballBehavior: TrackballBehavior(
              enable: true,
              activationMode: ActivationMode.singleTap,
              lineType: TrackballLineType.vertical,
              lineColor: AppTheme.primaryColor.withOpacity(0.3),
              lineWidth: 2,
              tooltipSettings: InteractiveTooltip(
                enable: true,
                color: AppTheme.primaryColor,
                textStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                format: 'point.y $yAxisLabel',
                borderRadius: 8,
              ),
              markerSettings: const TrackballMarkerSettings(
                markerVisibility: TrackballVisibilityMode.visible,
                height: 14,
                width: 14,
                color: Colors.white,
                borderWidth: 3,
                borderColor: AppTheme.primaryColor,
              ),
            ),
            primaryXAxis: CategoryAxis(
              majorGridLines: const MajorGridLines(width: 0),
              axisLine: const AxisLine(width: 0),
              labelStyle: TextStyle(
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w600,
              ),
              majorTickLines: const MajorTickLines(width: 0),
              plotBands: shadeBands,
            ),
            primaryYAxis: NumericAxis(
              isVisible: false,
              minimum: yRange.min,
              maximum: yRange.max,
              plotBands: horizontalLine,
            ),
            series: <CartesianSeries<ChartDataPoint, String>>[
              LineSeries<ChartDataPoint, String>(
                dataSource: data,
                xValueMapper: (ChartDataPoint point, _) => point.label,
                yValueMapper: (ChartDataPoint point, _) => point.value,
                color: AppTheme.primaryColor,
                width: 3,
                markerSettings: const MarkerSettings(
                  isVisible: true,
                  shape: DataMarkerType.circle,
                  height: 12,
                  width: 12,
                  color: AppTheme.primaryColor,
                  borderColor: Colors.white,
                  borderWidth: 3,
                ),
                // Mostrar el valor encima de cada punto
                dataLabelSettings: DataLabelSettings(
                  isVisible: true,
                  labelAlignment: ChartDataLabelAlignment.top,
                  textStyle: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: AppTheme.primaryColor,
                  ),
                ),
                dataLabelMapper: (ChartDataPoint point, _) =>
                    '${point.value.toStringAsFixed(1)} $yAxisLabel',
              ),
            ],
          ),
        ),

        // Overlay de carga
        if (isLoading)
          Container(
            height: 200,
            color: Colors.white.withOpacity(0.7),
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      ],
    );
  }

  /// Muestra el diálogo de filtros
  // --- CAMBIO: Ya no recibe metricType ---
  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          contentPadding: const EdgeInsets.all(20),
          content: SingleChildScrollView(
            child: FilterForm(
              // --- CAMBIO: Ya no se pasa metricType ---
              // metricType: metricType,
              inputDecoration: _inputDecoration,
              onApplyFilter: (filter) async {
                Navigator.of(dialogContext).pop();
                final progressProvider = context.read<ProgressProvider>();

                // --- CAMBIO: Aplica el filtro a AMBOS ---
                progressProvider.applyBodyFatFilter(filter);
                progressProvider.applyWeightFilter(filter);
              },
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(String hint, {bool showCalendar = false}) {
    // ... (Sin cambios)
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9AAEBF)),
      suffixIcon: showCalendar
          ? const Icon(
              Icons.calendar_month_rounded,
              size: 18,
              color: AppTheme.primaryColor,
            )
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.unselected),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.unselected),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
      ),
    );
  }
}

// ============== ENUMS ==============

enum MetricType {
  weight,
  bodyFat,
}

typedef InputDecorationCallback = InputDecoration Function(String,
    {bool showCalendar});

class FilterForm extends StatefulWidget {
  // --- CAMBIO: Se eliminó metricType ---
  // final MetricType metricType;
  final InputDecorationCallback inputDecoration;
  final Function(ProgressFilter filter) onApplyFilter;

  const FilterForm({
    super.key,
    // required this.metricType,
    required this.inputDecoration,
    required this.onApplyFilter,
  });

  @override
  State<FilterForm> createState() => _FilterFormState();
}

class _FilterFormState extends State<FilterForm> {
  // Estado para el Checkbox
  bool _isFilterApplied = true;

  // Estado para las Fechas
  DateTime? _startDate;
  DateTime? _endDate;

  String? _selectedPeriod;
  String? _selectedUnit; // Se mantiene para el futuro

  // Helper para formatear la fecha a 'dd-mm-aa'
  String _formatDate(DateTime? date) {
    // ... (Sin cambios)
    if (date == null) return 'dd-mm-aa';
    return '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';
  }

  // Función para mostrar el DatePicker
  Future<void> _selectDate(BuildContext context, bool isStart) async {
    // ... (Sin cambios, tu lógica de validación de fechas está bien)
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? now,
      firstDate: isStart ? DateTime(2020) : (_startDate ?? DateTime(2020)),
      lastDate: isStart ? (_endDate ?? now) : now,
      locale: const Locale('es', 'ES'),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              onSurface: AppTheme.primaryColor,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && picked.isAfter(_endDate!)) {
            _endDate = null;
          }
        } else {
          _endDate = picked;
          if (_startDate != null && picked.isBefore(_startDate!)) {
            _startDate = null;
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // El formulario ahora es genérico.
    const String filterTitle = 'Aplicar filtros a los gráficos.';

    // --- INICIO DE LA MODIFICACIÓN ---
    // Definimos el estilo del texto aquí para reusarlo
    const labelStyle = TextStyle(fontWeight: FontWeight.bold);

    final Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /*
          // UNIDAD DE MEDIDA (Oculta pero lista para el futuro)
          const Text('Unidad de Medida', style: labelStyle),
          RotatedDropdown<String>(
            value: _selectedUnit,
            // ...
          ),
          const SizedBox(height: 20),
        */

        // PERÍODO
        const Text('Período', style: labelStyle),
        RotatedDropdown<String>(
          value: _selectedPeriod,
          decoration: widget.inputDecoration('Selecciona período'),
          items: const [
            DropdownMenuItem(value: 'semanal', child: Text('Semanal')),
            DropdownMenuItem(value: 'mensual', child: Text('Mensual')),
            DropdownMenuItem(value: 'anual', child: Text('Anual')),
          ],
          onChanged: (val) {
            setState(() {
              _selectedPeriod = val;
            });
          },
          hint: 'Semanal, mensual, anual',
        ),
        const SizedBox(height: 20),

        // FECHA INICIO / FIN (Start Date & End Date)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- FECHA INICIO (con label "Desde") ---
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Desde', style: labelStyle),
                  const SizedBox(height: 3),
                  InkWell(
                    onTap: () => _selectDate(context, true),
                    child: IgnorePointer(
                      child: TextField(
                          decoration: widget.inputDecoration(
                              _formatDate(_startDate),
                              showCalendar: true)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // --- FECHA FIN (con label "Hasta") ---
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hasta', style: labelStyle),
                  const SizedBox(height: 3),
                  InkWell(
                    onTap: () => _selectDate(context, false),
                    child: IgnorePointer(
                      child: TextField(
                          decoration: widget.inputDecoration(
                              _formatDate(_endDate),
                              showCalendar: true)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        /* const SizedBox(height: 20),
        // --- FIN DE LA MODIFICACIÓN ---

        // CHECKBOX - Implementación de cambio de estado
        Row(
          children: [
            Checkbox(
              value: _isFilterApplied,
              onChanged: (bool? val) {
                setState(() {
                  _isFilterApplied = val ?? false;
                });
              },
              activeColor: AppTheme.primaryColor,
              shape: CircleBorder(),
            ),
            Text(filterTitle, style: const TextStyle(fontSize: 14)),
          ],
        ),*/
      ],
    );

    // Estructura final del diálogo (cabeza y botón de filtro)
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Personaliza tu vista',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor),
        ),
        const SizedBox(height: 5),
        const Text(
          'Personaliza tu progreso. Tú decides cómo verlo.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 20),
        // Contenido dinámico (FilterForm's content)
        content,
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: () {
            // 1. Crear el objeto de filtro
            final filter = ProgressFilter(
              fechaInicio: _startDate,
              fechaFin: _endDate,
              periodo: _selectedPeriod,
              // Dejamos 'unidad' como null por ahora
              unidad: null,
            );

            // 2. Llamar al callback que recibimos del widget
            widget.onApplyFilter(filter);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            minimumSize: const Size(double.infinity, 45),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          child: const Text('Filtrar',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
