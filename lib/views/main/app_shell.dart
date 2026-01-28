import 'package:adipix/providers/photo_upload_provider.dart';
import 'package:adipix/providers/plan_provider.dart';
import 'package:adipix/providers/progress_provider.dart';
import 'package:adipix/services/api_service.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/views/main/history_screen.dart';
import 'package:adipix/views/main/home_screen.dart';
import 'package:adipix/views/main/reminder_screen.dart';
import 'package:adipix/views/main/settings_screen.dart';
import 'package:adipix/views/main/streak_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AppShell extends StatefulWidget {
  final int initialIndex;

  const AppShell({super.key, this.initialIndex = 0});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700), // Duración del "pulso"
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Usamos 'read' porque es una acción única, no queremos escuchar cambios aquí
      context.read<PlanProvider>().loadPlanFromApi();
      context.read<ProgressProvider>().loadInitialData();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      HomeScreen(
        onTabChange: (int newIndex) {
          setState(() => _currentIndex = newIndex);
        },
      ),
      StreakScreen(),
      const ReminderScreen(), // Asumo que esta es la pantalla del botón central si no navega
      const HistoryScreen(),
      const SettingsScreen(),
    ];

    // Lógica de animación del botón central
    if (_currentIndex == 2) {
      if (!_animationController.isAnimating)
        _animationController.repeat(reverse: true);
    } else {
      if (_animationController.isAnimating) {
        _animationController.stop();
        _animationController.value = 1.0;
      }
    }

    final photoProvider = context.watch<PhotoUploadProvider>();
    final errorMessage = photoProvider.consumeError();

    if (errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(errorMessage, style: const TextStyle(color: Colors.white)),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 4),
          ),
        );
      });
    }

    // ✅ 2. ENVOLVEMOS EL SCAFFOLD EN UN STREAMBUILDER
    return StreamBuilder<bool>(
        stream: ApiService.internetStatusStream,
        initialData: ApiService.isOnline,
        builder: (context, snapshot) {
          // Obtenemos el estado (si es null asumimos true para evitar parpadeos al inicio)
          final bool isOnline = snapshot.data ?? true;

          // La lógica mágica: ¿Debemos mostrar el contenido?
          // SÍ, si hay internet.
          // SÍ, si no hay internet pero estamos en AJUSTES (index 4).
          final bool canShowContent = isOnline || _currentIndex == 4;

          return Scaffold(
            // ✅ 3. Cuerpo condicional
            body: SafeArea(
              child: canShowContent
                  ? IndexedStack(
                      index: _currentIndex,
                      children: screens,
                    )
                  : _buildNoConnectionScreen(), // Vista de bloqueo
            ),
            bottomNavigationBar: Container(
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(Icons.home, 'Inicio', 0, isOnline),
                  _buildNavItem(Icons.show_chart, 'Racha', 1, isOnline),
                  // Botón central
                  Transform.translate(
                    offset: const Offset(0, -20),
                    child: FadeTransition(
                      opacity:
                          Tween(begin: 0.6, end: 1.0).animate(CurvedAnimation(
                        parent: _animationController,
                        curve: Curves.easeInOut,
                      )),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          // Lo ponemos gris si no hay red y no estamos en settings
                          color: (!isOnline)
                              ? Colors.grey
                              : (_currentIndex == 2
                                  ? AppTheme.primaryColor
                                  : const Color(0xFF003366)),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 4)),
                          ],
                        ),
                        child: IconButton(
                          onPressed: () {
                            // Si no hay red, mostramos mensaje y no navegamos (excepto si ya estamos en 4 y queremos ir a 4, que es redundante)
                            if (!isOnline) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(const SnackBar(
                                content: Text("Sin conexión a internet"),
                                duration: Duration(seconds: 1),
                              ));
                              return;
                            }

                            if (_currentIndex == 2) {
                              Navigator.pushNamed(context, '/body_track');
                            } else {
                              setState(() => _currentIndex = 2);
                            }
                          },
                          icon: const Icon(Icons.fit_screen_outlined,
                              color: Colors.white, size: 30),
                        ),
                      ),
                    ),
                  ),
                  _buildNavItem(Icons.history, 'Historial', 3, isOnline),
                  _buildNavItem(Icons.settings, 'Ajustes', 4,
                      true), // ✅ Ajustes SIEMPRE habilitado
                ],
              ),
            ),
          );
        });
  }

  Widget _buildNavItem(IconData icon, String label, int index, bool isOnline) {
    final isSelected = _currentIndex == index;
    // Si no es el índice 4 (Ajustes) y no hay internet, lo mostramos deshabilitado visualmente
    final bool isDisabled = !isOnline && index != 4;

    final color = isDisabled
        ? Colors.grey.withOpacity(0.3)
        : (isSelected ? AppTheme.primaryColor : Colors.grey);

    return InkWell(
      onTap: () {
        // Permitimos hacer tap SIEMPRE.
        // Si no hay internet, al hacer tap en Home (0), el `body` cambiará a la pantalla de error
        // Si hace tap en Ajustes (4), el `body` cambiará a Ajustes.
        setState(() {
          _currentIndex = index;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4.0),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoConnectionScreen() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_rounded, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 20),
          Text(
            "Sin conexión a internet",
            style: TextStyle(
                fontSize: 18,
                color: Colors.grey[800],
                fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Por favor revisa tu conexión. Solo puedes acceder a la configuración.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () {
              // Intento manual de reconexión
              // ApiService.checkRealInternet(); // Podrías exponer este método públicamente si quieres
              setState(() {}); // Reconstruye para ver si el Stream actualizó
            },
            child: const Text("Reintentar"),
          )
        ],
      ),
    );
  }
}
