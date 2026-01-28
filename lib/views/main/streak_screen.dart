import 'dart:collection'; // Para LinkedHashMap
import 'dart:async'; // Para TimeoutException
import 'package:adipix/extensions/string_extension.dart';
import 'package:adipix/models/plan_model.dart';
import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/providers/plan_provider.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/widgets/streak_week.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

class StreakScreen extends StatefulWidget {
  @override
  _StreakScreenState createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  // Estado de la UI
  bool isNutritionalPlan = true;
  Color undone = Color(0xFFDDE4EB);

  // --- ✅ 1. MANEJO DEL ESTADO DE LOS DÍAS ---
  final int _today = DateTime.now().weekday; // Lunes=1, Domingo=7
  late int _selectedDay; // El día que el usuario está viendo (Lunes=1, etc.)

  @override
  void initState() {
    super.initState();
    // Al iniciar, el día seleccionado es 'hoy'
    _selectedDay = _today;
  }

  @override
  void dispose() {
    // Limpiar caché al salir de la pantalla
    VideoGifPlayer.pauseAllVideos();
    super.dispose();
  }

  // --- ✅ 2. TRANSFORMADOR DE DATOS: NUTRICIÓN (MODIFICADO) ---
  /// Convierte el [PlanNutricional] de Hive a la estructura que la UI espera
  /// para un DÍA ESPECÍFICO.
  Map<String, List<Map<String, dynamic>>> _getNutritionDataForDay(
      PlanNutricional plan, int dayOfWeek) {
    // Filtra las comidas que están programadas para el 'dayOfWeek'
    final mealsForDay = plan.comidasPlan
        .where((cp) => cp.diasSemana.contains(dayOfWeek))
        .toList();

    // Ordena por 'ordenComida'
    mealsForDay.sort((a, b) => a.ordenComida.compareTo(b.ordenComida));

    // Usa LinkedHashMap para mantener el orden de inserción
    final Map<String, List<Map<String, dynamic>>> nutritionMap =
        LinkedHashMap();

    for (final comidaPlan in mealsForDay) {
      if (comidaPlan.comidas.isNotEmpty) {
        final Comida comida = comidaPlan.comidas.first;
        final List<Alimento> alimentos = comida.alimentos;

        nutritionMap[comida.descripcion] = alimentos.map((alimento) {
          return {
            'nombre': alimento.descripcion,
            'cantidad':
                '${alimento.cantidadComida.toStringAsFixed(0)} ${alimento.unidad}',
            'kcal': alimento.cal,
            'proteinas': alimento.prot,
            'grasas': alimento.grasas,
            'carbohidratos': alimento.carb,
            // ✅ Check desactivado (fijo en false)
            'seleccionado': false,
          };
        }).toList();
      }
    }
    return nutritionMap;
  }

  // --- ✅ 3. TRANSFORMADOR DE DATOS: DEPORTE (MODIFICADO CON VARIANTES) ---
  /// Convierte el [PlanDeportivo] de Hive a la estructura que la UI espera
  /// para un DÍA ESPECÍFICO, incluyendo las variantes.
  Map<String, List<Map<String, dynamic>>> _getSportDataForDay(
      PlanDeportivo plan, int dayOfWeek) {
    // Filtra las rutinas que están programadas para el 'dayOfWeek'
    final routinesForDay =
        plan.planRutinas.where((r) => r.diaSemana.contains(dayOfWeek)).toList();

    // Ordena por 'ordenSemana'
    routinesForDay.sort((a, b) => a.ordenSemana.compareTo(b.ordenSemana));

    final Map<String, List<Map<String, dynamic>>> sportMap = LinkedHashMap();

    for (final rutina in routinesForDay) {
      for (final ejercicioPlan in rutina.ejerciciosPlan) {
        final String category = ejercicioPlan.descripcion;
        final List<Map<String, dynamic>> exercises =
            ejercicioPlan.ejercicios.map((ej) {
          return {
            'nombre': ej.nombreEj,
            'series': ej.cantSeries,
            'reps': 0, // El modelo no tiene reps, adaptamos la UI
            // ✅ Check desactivado (fijo en false)
            'seleccionado': false,
            // ✅ NUEVO: Agregamos las variantes del ejercicio
            'variantes': ej.variantes,
          };
        }).toList();

        if (sportMap.containsKey(category)) {
          sportMap[category]!.addAll(exercises);
        } else {
          sportMap[category] = exercises;
        }
      }
    }
    return sportMap;
  }

  @override
  Widget build(BuildContext context) {
    final planProvider = context.watch<PlanProvider>();
    final authProvider = context.watch<AuthService>();

    // ✅ 4. LÓGICA DE DÍAS COMPLETADOS (basado en 'hoy')
    // TODO: Reemplazar esta lógica simulada por un 'ProgressProvider'
    final daysData = WeeklyStreakHelper.createWeek(
      mondayCompleted:
          _today > 1, // Lunes (1) se marca si hoy es Martes (2) o posterior
      tuesdayCompleted:
          _today > 2, // Martes (2) se marca si hoy es Miércoles (3) o posterior
      wednesdayCompleted: _today > 3,
      thursdayCompleted: _today > 4,
      fridayCompleted: _today > 5,
      saturdayCompleted: _today > 6,
      sundayCompleted: false, // Domingo (7) nunca se marca como completado
    );

    if (planProvider.isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (!planProvider.hasPlan || planProvider.plan == null) {
      return Center(
        child: GestureDetector(
          onTap: () {
            //planProvider.testUpload();
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "No tienes un plan activo.",
                style: TextStyle(color: AppTheme.secondaryColor, fontSize: 18),
              ),
              Icon(Icons.attribution, size: 80, color: AppTheme.secondaryColor),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selector de planes
            Container(
              padding: EdgeInsets.all(5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: AppTheme.unselected,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPlanTab('Plan nutricional', isNutritionalPlan),
                  _buildPlanTab('Plan deportivo', !isNutritionalPlan),
                ],
              ),
            ),

            SizedBox(height: 24),

            // ✅ 5. WIDGET DE SEMANA INTERACTIVO
            WeeklyStreakWidget(
              days: daysData,
              selectedDay: _selectedDay, // Pasa el día resaltado
              onDaySelected: (day) {
                // Recibe el día tocado (ej. 1 para Lunes)
                setState(() {
                  _selectedDay = day; // Actualiza el estado
                });
              },
            ),

            SizedBox(height: 24),

            // --- 6. MANEJO DE ESTADOS (MODIFICADO) ---
            Expanded(
              child: Builder(
                builder: (context) {
                  final plan = planProvider.plan!;

                  // ✅ Llama a los transformadores usando el DÍA SELECCIONADO
                  final Map<String, List<Map<String, dynamic>>> nutritionData =
                      _getNutritionDataForDay(
                          plan.reply.planNutricional, _selectedDay);
                  final Map<String, List<Map<String, dynamic>>> sportData =
                      _getSportDataForDay(
                          plan.reply.planDeportivo, _selectedDay);

                  // Pasa los datos transformados y el nombre del día
                  return _buildDailyPlanList(
                    nutricion: isNutritionalPlan,
                    data: isNutritionalPlan ? nutritionData : sportData,
                    dayTitle: _getDayName(_selectedDay), // ✅ Pasa el título
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanTab(String text, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            isNutritionalPlan = text == 'Plan nutricional';
          });
        },
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: selected
                ? Color.fromARGB(255, 255, 255, 255)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                color: Color(0xFF0B2E56),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- ✅ 7. WIDGET DE UI MODIFICADO CON VARIANTES ---
  /// Acepta el título del día para mostrar "Nutrición del Martes"
  Widget _buildDailyPlanList({
    required bool nutricion,
    required Map<String, List<Map<String, dynamic>>> data,
    required String dayTitle,
  }) {
    if (data.isEmpty) {
      return Center(
        child: Text(
          // ✅ Título dinámico para día de descanso
          "¡Día de descanso! No hay ${nutricion ? 'comidas' : 'ejercicios'} para el $dayTitle.",
          style: TextStyle(color: AppTheme.secondaryColor),
        ),
      );
    }

    return ListView(
      children: [
        Text(
          // ✅ Título dinámico para el plan
          nutricion ? 'Nutrición del $dayTitle' : 'Ejercicios del $dayTitle',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Color(0xFF0B2E56),
          ),
        ),
        SizedBox(height: 16),
        ...data.entries.map((entry) {
          String category = entry.key; // "Desayuno" o "Fuerza"
          List<Map<String, dynamic>> items = entry.value;

          return Container(
            margin: EdgeInsets.only(bottom: 16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xFFF2F6FA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Etiqueta (Desayuno, Fuerza, etc.)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Color(0xFFD7E0F3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    category.capitalize(),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0B2E56),
                    ),
                  ),
                ),
                SizedBox(height: 12),

                // Lista de Items (Alimentos o Ejercicios)
                ...items.map((item) {
                  // ✅ Check desactivado
                  bool selected = item['seleccionado']; // Siempre será 'false'
                  String subtitle;
                  if (nutricion) {
                    subtitle = item['cantidad'];
                  } else {
                    subtitle = '${item["series"]} series';
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ROW PRINCIPAL (Sin cambios)
                        InkWell(
                          onTap: null, // <-- CHECKS DESACTIVADOS
                          child: Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item['nombre'].toString().capitalize(),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          nutricion
                                              ? Icons.kitchen
                                              : Icons.fitness_center,
                                          size: 16,
                                          color: Color(0xFF8B98B4),
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          subtitle,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF8B98B4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              if (nutricion)
                                Expanded(
                                  flex: 5,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _buildInfoNutricional(
                                          '${item['kcal']}', 'Kcal'),
                                      _buildInfoNutricional(
                                          '${item['proteinas']}', 'Prot.'),
                                      _buildInfoNutricional(
                                          '${item['grasas']}', 'Grasas'),
                                      _buildInfoNutricional(
                                          '${item['carbohidratos']}', 'Carb.'),
                                    ],
                                  ),
                                ),
                              SizedBox(width: 8),
                            ],
                          ),
                        ),

                        // ✅ NUEVO: MOSTRAR VARIANTES COMO GIF (solo para ejercicios)
                        if (!nutricion && item['variantes'] != null)
                          _buildVariantesList(item['variantes']),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          );
        }),
        SizedBox(height: 20),
      ],
    );
  }

  // ✅ NUEVO WIDGET: Lista de variantes con videos como GIF
  Widget _buildVariantesList(List<VarianteEjercicio> variantes) {
    if (variantes.isEmpty) return SizedBox.shrink();

    return Container(
      margin: EdgeInsets.only(top: 12, left: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: variantes.map((variante) {
          return _buildVarianteItem(variante);
        }).toList(),
      ),
    );
  }

  // ✅ NUEVO WIDGET: Item individual de variante con videos como GIF
  Widget _buildVarianteItem(VarianteEjercicio variante) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFD7E0F3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nombre de la variante
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Color(0xFFE8F0FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.fitness_center,
                  size: 16,
                  color: Color(0xFF093C7E),
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  variante.variante,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0B2E56),
                  ),
                ),
              ),
            ],
          ),

          // Videos en horizontal scroll centrados
          if (variante.media.isNotEmpty) ...[
            SizedBox(height: 12),
            Center(
              child: SizedBox(
                height: 200,
                child: ListView.builder(
                  shrinkWrap: true,
                  scrollDirection: Axis.horizontal,
                  itemCount: variante.media.length,
                  itemBuilder: (context, index) {
                    final media = variante.media[index];
                    return Container(
                      width: 180,
                      margin: EdgeInsets.only(
                        right: index < variante.media.length - 1 ? 12 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Label del ángulo
                          if (variante.media.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(0xFF093C7E),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  media.angulo.capitalize(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          // Video como GIF
                          Expanded(
                            child: VideoGifPlayer(
                              videoUrl: media.url,
                              key: ValueKey(media.url),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoNutricional(String valor, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          valor,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0B2E56),
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF8B98B4),
          ),
        ),
      ],
    );
  }

  // ✅ 8. FUNCIÓN HELPER PARA OBTENER EL NOMBRE DEL DÍA
  String _getDayName(int weekday) {
    switch (weekday) {
      case 1:
        return 'Lunes';
      case 2:
        return 'Martes';
      case 3:
        return 'Miércoles';
      case 4:
        return 'Jueves';
      case 5:
        return 'Viernes';
      case 6:
        return 'Sábado';
      case 7:
        return 'Domingo';
      default:
        return 'Día';
    }
  }
}

// ✅ SUPER OPTIMIZADO: Video Player con caché LRU, lazy loading y precarga
class VideoGifPlayer extends StatefulWidget {
  final String videoUrl;

  const VideoGifPlayer({Key? key, required this.videoUrl}) : super(key: key);

  @override
  _VideoGifPlayerState createState() => _VideoGifPlayerState();

  // Métodos estáticos para gestión global
  static void pauseAllVideos() {
    _VideoCache.pauseAll();
  }

  static void clearCache() {
    _VideoCache.clearAll();
  }
}

class _VideoGifPlayerState extends State<VideoGifPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  bool _isVisible = false;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    // No cargar inmediatamente, esperar a que sea visible
  }

  Future<void> _initializeVideo() async {
    if (_isDisposed || _controller != null) return;

    try {
      // Obtener del caché o crear nuevo
      _controller = await _VideoCache.getController(widget.videoUrl);

      if (_isDisposed) {
        return;
      }

      if (_controller!.value.isInitialized) {
        setState(() {
          _isInitialized = true;
        });
        if (_isVisible && !_isDisposed) {
          _controller!.play();
        }
      } else {
        _controller!.addListener(_videoListener);

        // Agregar timeout de 30 segundos para inicialización
        await Future.any([
          _controller!.initialize(),
          Future.delayed(Duration(seconds: 30)).then((_) {
            throw TimeoutException('Video initialization timeout after 30s');
          }),
        ]);

        if (_isDisposed) return;

        await _controller!.setLooping(true);
        await _controller!.setVolume(0.0);

        if (mounted && !_isDisposed) {
          setState(() {
            _isInitialized = true;
          });

          if (_isVisible) {
            await _controller!.play();
          }
        }
      }
    } catch (e) {
      print('❌ Error inicializando ${widget.videoUrl}: $e');
      if (mounted && !_isDisposed) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  void _videoListener() {
    if (_isDisposed || !mounted) return;

    if (_controller != null && _isInitialized && _isVisible) {
      if (!_controller!.value.isPlaying && !_controller!.value.hasError) {
        _controller!.play();
      }

      if (_controller!.value.hasError && !_hasError) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    if (_isDisposed || !mounted) return;

    final wasVisible = _isVisible;
    _isVisible =
        info.visibleFraction > 0.1; // Reducido a 0.1 para detectar antes

    if (_isVisible && !wasVisible) {
      if (!_isInitialized && !_hasError) {
        print('📺 Video visible, iniciando carga: ${widget.videoUrl}');
        _initializeVideo();
      } else if (_isInitialized && _controller != null) {
        _controller!.play();
      }
    } else if (!_isVisible && wasVisible) {
      if (_controller != null && _isInitialized) {
        _controller!.pause();
      }
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _isVisible = false;

    if (_controller != null) {
      _controller!.removeListener(_videoListener);
      _controller!.pause();
      // Liberar referencia del caché
      _VideoCache.releaseController(widget.videoUrl);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      key: Key('video_${widget.videoUrl}_${DateTime.now().millisecond}'),
      onVisibilityChanged: _onVisibilityChanged,
      child: Container(
        decoration: BoxDecoration(
          color: Color(0xFFF2F6FA),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Center(
          child: _hasError
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, color: Colors.grey, size: 32),
                    SizedBox(height: 8),
                    Text(
                      'Error al cargar',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _hasError = false;
                          _isInitialized = false;
                        });
                        _initializeVideo();
                      },
                      style: ElevatedButton.styleFrom(
                        padding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        backgroundColor: Color(0xFF093C7E),
                      ),
                      child: Text(
                        'Reintentar',
                        style: TextStyle(fontSize: 11, color: Colors.white),
                      ),
                    ),
                  ],
                )
              : _isInitialized && _controller != null
                  ? FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: _controller!.value.size.width,
                        height: _controller!.value.size.height,
                        child: VideoPlayer(_controller!),
                      ),
                    )
                  : SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Color(0xFF093C7E),
                        strokeWidth: 2,
                      ),
                    ),
        ),
      ),
    );
  }
}

// ✅ Sistema de caché LRU mejorado - SIN DISPOSE de controllers activos
class _VideoCache {
  static final Map<String, VideoPlayerController> _cache = {};
  static final Map<String, DateTime> _lastUsed = {};
  static final Map<String, int> _refCount = {}; // Contador de referencias
  static const int _maxCache = 3;
  static const Duration _cacheExpiry = Duration(minutes: 5);

  static Future<VideoPlayerController> getController(String url) async {
    // Limpiar caché expirado (solo los que no están en uso)
    _cleanExpired();

    // Si existe, incrementar ref count y devolver
    if (_cache.containsKey(url)) {
      _lastUsed[url] = DateTime.now();
      _refCount[url] = (_refCount[url] ?? 0) + 1;
      print('✅ Caché hit: $url (refs: ${_refCount[url]})');
      return _cache[url]!;
    }

    // Si el caché está lleno, eliminar el menos usado SIN referencias
    if (_cache.length >= _maxCache) {
      _evictLRU();
    }

    // Crear nuevo controller con reintentos
    print('🆕 Creando: $url');
    int retryCount = 0;
    const maxRetries = 2;

    while (retryCount <= maxRetries) {
      try {
        final controller = VideoPlayerController.networkUrl(
          Uri.parse(url),
          videoPlayerOptions: VideoPlayerOptions(
            mixWithOthers: true,
            allowBackgroundPlayback: false,
          ),
          httpHeaders: {
            'Accept-Encoding': 'identity',
            'User-Agent': 'Flutter Video Player',
          },
        );

        _cache[url] = controller;
        _lastUsed[url] = DateTime.now();
        _refCount[url] = 1;
        print('✨ Controller creado exitosamente: $url');

        return controller;
      } catch (e) {
        retryCount++;
        print('⚠️ Reintento $retryCount/$maxRetries para $url: $e');
        if (retryCount > maxRetries) {
          print('❌ Falló crear controller para: $url');
          rethrow;
        }
        // Esperar 1 segundo antes de reintentar
        await Future.delayed(Duration(seconds: 1));
      }
    }

    // Este punto nunca se alcanza pero evita warnings del compilador
    throw Exception('No se pudo crear controller para: $url');
  }

  static void releaseController(String url) {
    if (_refCount.containsKey(url)) {
      _refCount[url] = (_refCount[url]! - 1).clamp(0, 999);
      print('📉 Release: $url (refs: ${_refCount[url]})');
    }
  }

  static void _cleanExpired() {
    final now = DateTime.now();
    final expired = <String>[];

    _lastUsed.forEach((url, time) {
      // Solo limpiar si no tiene referencias activas
      if (now.difference(time) > _cacheExpiry && (_refCount[url] ?? 0) == 0) {
        expired.add(url);
      }
    });

    for (final url in expired) {
      print('⏰ Expirado: $url');
      _cache[url]?.pause();
      _cache[url]?.dispose();
      _cache.remove(url);
      _lastUsed.remove(url);
      _refCount.remove(url);
    }
  }

  static void _evictLRU() {
    if (_lastUsed.isEmpty) return;

    // Encontrar el menos usado SIN referencias activas
    String? lruUrl;
    DateTime? oldestTime;

    _lastUsed.forEach((url, time) {
      final refs = _refCount[url] ?? 0;
      if (refs == 0) {
        if (oldestTime == null || time.isBefore(oldestTime!)) {
          oldestTime = time;
          lruUrl = url;
        }
      }
    });

    if (lruUrl != null) {
      print('🗑️ Evicted LRU: $lruUrl');
      _cache[lruUrl]?.pause();
      _cache[lruUrl]?.dispose();
      _cache.remove(lruUrl);
      _lastUsed.remove(lruUrl);
      _refCount.remove(lruUrl);
    } else {
      print('⚠️ No se puede evictar, todos en uso');
    }
  }

  static void pauseAll() {
    for (var controller in _cache.values) {
      controller.pause();
    }
    print('⏸️ Todos pausados');
  }

  static void clearAll() {
    // Solo limpiar los que NO tienen referencias
    final toRemove = <String>[];
    _refCount.forEach((url, refs) {
      if (refs == 0) {
        toRemove.add(url);
      }
    });

    for (final url in toRemove) {
      _cache[url]?.pause();
      _cache[url]?.dispose();
      _cache.remove(url);
      _lastUsed.remove(url);
      _refCount.remove(url);
    }

    print('🧹 Caché limpiado (${toRemove.length} controllers)');
  }
}
