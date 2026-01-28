// lib/utils/request_handler.dart

import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dialog_helper.dart';

class RequestHandler {
  /// Maneja cualquier llamada a la API con loading y errores automáticos
  static Future<ApiResponse<T>?> handle<T>(
    BuildContext context,
    Future<ApiResponse<T>> Function() apiCall, {
    bool showLoading = true,
    bool showErrorDialog = true,
  }) async {
    FocusScope.of(context).unfocus();

    final navigator = Navigator.of(context, rootNavigator: true);

    // 1. Muestra el diálogo de carga
    if (showLoading) {
      DialogHelper.showLoadingDialog(context);
    }

    ApiResponse<T>? response;

    try {
      // 2. Ejecuta la llamada a la API
      response = await apiCall();
    } catch (e) {
      // Excepción inesperada
      final errorTitle = 'Ocurrió un error de conexión: ${e.toString()}';
      response = ApiResponse.error(
        description: 'Error de conexión', // O puedes usar errorTitle aquí
        error: ApiError(
          code: 'CONNECTION_ERROR',
          title: errorTitle,
          validationErrors: {}, // No es un error de validación
        ),
        // El statusCode 500 es un supuesto, puedes dejarlo en null si prefieres
        statusCode: 500,
      );
    } finally {
      // 3. Cierra el diálogo de carga SIEMPRE
      if (showLoading && navigator.canPop()) {
        navigator.pop();
      }
    }

    // 4. Si hay error, mostrar diálogo
    if (response != null && response.hasError && showErrorDialog) {
      print("hola");
      DialogHelper.showErrorDialog(
        context,
        response.error!.message,
      );
      return null;
    }

    // 5. Si fue exitosa, devolver la respuesta
    return response;
  }

  /// Maneja una acción completa (útil para operaciones sin respuesta específica)
  static Future<bool> handleAction(
    BuildContext context,
    Future<void> Function() action, {
    bool showLoading = true,
  }) async {
    FocusScope.of(context).unfocus();
    final navigator = Navigator.of(context, rootNavigator: true);

    if (showLoading) {
      DialogHelper.showLoadingDialog(context);
    }

    Object? error;

    try {
      await action();
    } catch (e) {
      error = e;
    } finally {
      if (showLoading && navigator.canPop()) {
        navigator.pop();
      }
    }

    if (error != null) {
      DialogHelper.showErrorDialog(
        context,
        error.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }

    return true;
  }
}
