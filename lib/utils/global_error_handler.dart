// lib/utils/global_error_handler.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class GlobalErrorHandler {
  /// Inicializar el manejador global de errores
  static void initialize() {
    // ✅ 1. Captura errores de Flutter (widgets, rendering, etc.)
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      _handleFlutterError(details);
    };

    // ✅ 2. Captura errores asíncronos no manejados (Futures, async/await)
    PlatformDispatcher.instance.onError = (error, stack) {
      _handlePlatformError(error, stack);
      return true; // Indica que el error fue manejado
    };

    // ✅ 3. Widget de error personalizado
    ErrorWidget.builder = (FlutterErrorDetails details) {
      return buildErrorWidget(details);
    };
  }

  /// ✅ Manejo de errores de Flutter
  static void _handleFlutterError(FlutterErrorDetails details) {
    if (kDebugMode) {
      // En desarrollo: mostrar el error completo
      debugPrint('🔴 Flutter Error: ${details.exception}');
      debugPrint('Stack trace: ${details.stack}');
    } else {
      // En producción: log silencioso
      _logErrorToService(
        'Flutter Error',
        details.exception,
        details.stack,
      );
    }
  }

  /// ✅ Manejo de errores de plataforma/async
  static void _handlePlatformError(Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('🔴 Platform/Async Error: $error');
      debugPrint('Stack trace: $stack');
    } else {
      _logErrorToService('Platform Error', error, stack);
    }
  }

  /// ✅ Manejo de errores de Zone
  static void handleZoneError(Object error, StackTrace stack) {
    if (kDebugMode) {
      debugPrint('🔴 Zone Error: $error');
      debugPrint('Stack trace: $stack');
    } else {
      _logErrorToService('Zone Error', error, stack);
    }
  }

  /// Envía errores a un servicio de logging (opcional)
  static void _logErrorToService(
    String type,
    Object error,
    StackTrace? stack,
  ) {
    // TODO: Integrar servicios de logging:
    // - Sentry: Sentry.captureException(error, stackTrace: stack);
    // - Firebase Crashlytics: FirebaseCrashlytics.instance.recordError(error, stack);
    // - Bugsnag: Bugsnag.notify(error, stack);

    debugPrint('📤 [$type] Error logged');
    debugPrint('Error: $error');
    if (stack != null) {
      debugPrint('Stack: ${stack.toString().split('\n').take(5).join('\n')}');
    }
  }

  /// Widget de error personalizado
  static Widget buildErrorWidget(FlutterErrorDetails details) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.red,
                    size: 80,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Oops! Algo salió mal',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Ha ocurrido un error inesperado.\nPor favor, reinicia la aplicación.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (kDebugMode) ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.red.shade200,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '🐛 Debug Info:',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            details.exception.toString(),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.red.shade900,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      // En producción, podrías reiniciar la app aquí
                      debugPrint('🔄 Usuario solicitó reiniciar');
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Helper para reportar errores manualmente desde la app
  static void reportError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
  }) {
    if (kDebugMode) {
      debugPrint(
          '🔴 Manual Error Report${context != null ? ' [$context]' : ''}');
      debugPrint('Error: $error');
      if (stackTrace != null) {
        debugPrint('Stack: $stackTrace');
      }
    } else {
      _logErrorToService(
        context ?? 'Manual Report',
        error,
        stackTrace,
      );
    }
  }
}
