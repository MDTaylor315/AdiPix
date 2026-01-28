// lib/views/splash_screen.dart

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

enum ScreenState { loading, permissionDenied, readyToNavigate }

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  ScreenState _screenState = ScreenState.loading;

  static const Duration _fadeDelay = Duration(seconds: 1);
  static const Duration _logoDisplayDelay = Duration(seconds: 1);

  @override
  void initState() {
    super.initState();
    _startAppFlow();
  }

  /// Inicia el flujo completo: Animación, AuthService, y verificación de permisos.
  void _startAppFlow() async {
    // 1. Esperar la animación de inicio
    await Future.delayed(_fadeDelay);
    await Future.delayed(_logoDisplayDelay);

    if (!mounted) return;

    // 2. Esperar a que AuthService se inicialice
    final authService = context.read<AuthService>();

    // ✅ Esperar a que termine de inicializarse
    if (!authService.isInitialized) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
      _startAppFlow(); // Recursivamente reintentar
      return;
    }

    // 3. Verificar y solicitar permiso de cámara
    final bool isCameraGranted = await _checkAndRequestCameraPermission();

    if (!mounted) return;

    if (isCameraGranted) {
      // ✅ NUEVA LÓGICA: Decidir navegación basada en autenticación y firstSession
      _navigateBasedOnAuthState(authService);
    } else {
      // Si el permiso NO fue concedido, mostrar la pantalla de denegación
      setState(() {
        _screenState = ScreenState.permissionDenied;
      });
    }
  }

  // ✅ NUEVO: Lógica de navegación inteligente
  void _navigateBasedOnAuthState(AuthService authService) {
    if (!authService.isAuthenticated) {
      // Usuario NO autenticado → Login
      debugPrint('🔓 Usuario no autenticado → /auth');
      Navigator.pushNamedAndRemoveUntil(context, '/auth', (route) => false);
      return;
    }

    // Usuario autenticado
    final user = authService.user!;
    debugPrint('👤 Usuario autenticado: ${user.email}');
    debugPrint('📸 isFirstSession: ${user.isFirstSession}');

    if (user.isFirstSession) {
      // ✅ Primera sesión: obligar a tomar fotos
      debugPrint('📷 Navegando a /body_track (primera sesión obligatoria)');
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/body_track',
        (route) => false, // ✅ Limpiar todo el stack
      );
    } else {
      // ✅ Sesión normal: ir al home
      debugPrint('🏠 Navegando a /app_shell');
      Navigator.pushNamedAndRemoveUntil(
        context,
        '/app_shell',
        (route) => false,
      );
    }
  }

  /// Lógica de solicitud de permiso de cámara.
  Future<bool> _checkAndRequestCameraPermission() async {
    final status = await Permission.camera.status;

    if (status.isGranted) {
      return true;
    } else {
      final newStatus = await Permission.camera.request();
      return newStatus.isGranted;
    }
  }

  /// Función que se llama cuando el usuario presiona el botón de reintento.
  void _onRetryPressed() async {
    setState(() {
      _screenState = ScreenState.loading;
    });

    final isPermanentlyDenied = await Permission.camera.isPermanentlyDenied;

    if (isPermanentlyDenied) {
      await openAppSettings();
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (!mounted) return;
    _startAppFlow();
  }

  @override
  Widget build(BuildContext context) {
    if (_screenState == ScreenState.permissionDenied) {
      return _buildPermissionDeniedScreen(context);
    }

    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      body: Center(
        child: Image.asset("assets/img/logo.png", width: width * 0.5),
      ),
    );
  }

  Widget _buildPermissionDeniedScreen(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 100,
                color: AppTheme.secondaryColor,
              ),
              const SizedBox(height: 30),
              const Text(
                'Acceso a la Cámara Requerido',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.secondaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 15),
              const Text(
                'Necesitas activar el permiso de la cámara para poder tomar fotos de tu progreso y continuar con la aplicación.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 50),
              ElevatedButton(
                onPressed: _onRetryPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryColor,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Activar Permiso',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
