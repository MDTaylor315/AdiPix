// lib/widgets/upload_status_indicator.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/photo_upload_provider.dart';
import '../models/PhotoUploadState.dart';

/// ✅ Banner pequeño para mostrar en la parte superior de las vistas
class UploadStatusIndicator extends StatelessWidget {
  const UploadStatusIndicator({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final uploadProvider = context.watch<PhotoUploadProvider>();

    // ✅ Solo mostrar si hay algo en proceso o falló
    if (uploadProvider.isIdle ||
        (uploadProvider.hasCompleted && !uploadProvider.hasPreviousData)) {
      return const SizedBox.shrink();
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: _getBackgroundColor(uploadProvider.uploadState.status),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ✅ Icono animado
          if (uploadProvider.isProcessing)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          else if (uploadProvider.hasFailed)
            const Icon(Icons.error_outline, color: Colors.white, size: 20)
          else if (uploadProvider.hasCompleted)
            const Icon(Icons.check_circle_outline,
                color: Colors.white, size: 20),

          const SizedBox(width: 12),

          // ✅ Texto
          Expanded(
            child: Text(
              _getMessage(uploadProvider.uploadState.status),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // ✅ Botón de acción
          if (uploadProvider.hasFailed)
            TextButton(
              onPressed: () => uploadProvider.retryUpload(),
              style: TextButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Reintentar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            )
          else if (uploadProvider.hasCompleted)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 18),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: () => uploadProvider.markAsViewed(),
            ),
        ],
      ),
    );
  }

  Color _getBackgroundColor(UploadStatus status) {
    switch (status) {
      case UploadStatus.uploading:
        return Colors.blue.shade600;
      case UploadStatus.processing:
        return Colors.orange.shade600;
      case UploadStatus.completed:
        return Colors.green.shade600;
      case UploadStatus.failed:
        return Colors.red.shade600;
      default:
        return Colors.grey;
    }
  }

  String _getMessage(UploadStatus status) {
    switch (status) {
      case UploadStatus.uploading:
        return '📤 Subiendo tus fotos...';
      case UploadStatus.processing:
        return '⚙️ Analizando tu composición corporal...';
      case UploadStatus.completed:
        return '✅ Análisis completado. ¡Revisa tus nuevos resultados!';
      case UploadStatus.failed:
        return '❌ Error al procesar. Toca "Reintentar".';
      default:
        return '';
    }
  }
}
