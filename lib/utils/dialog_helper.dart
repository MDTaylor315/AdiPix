// lib/utils/dialog_helper.dart

import 'package:flutter/material.dart';

class DialogHelper {
  /// Muestra un diálogo de carga
  static void showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Cargando...'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Muestra un diálogo de error
  static void showErrorDialog(
    BuildContext context,
    String message, {
    String title = 'Error',
    VoidCallback? onClose,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onClose?.call();
            },
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  /// Muestra un diálogo de éxito
  static void showSuccessDialog(
    BuildContext context,
    String message, {
    String title = 'Éxito',
    VoidCallback? onClose,
  }) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onClose?.call();
            },
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
  }

  /// Muestra un SnackBar de éxito
  static void showSuccessSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
