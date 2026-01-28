// lib/models/photo_upload_state.dart

enum UploadStatus {
  idle, // No hay proceso en curso
  uploading, // Subiendo fotos
  processing, // Servidor procesando (cálculos)
  completed, // Completado exitosamente
  failed, // Falló
}

class PhotoUploadState {
  final UploadStatus status;
  final String? frontalImagePath;
  final String? lateralImagePath;
  final DateTime? uploadStartedAt;
  final String? errorMessage;
  final Map<String, dynamic>? latestResults; // ✅ Últimos resultados exitosos
  final Map<String, dynamic>?
      previousResults; // ✅ Resultados anteriores (cache)

  PhotoUploadState({
    required this.status,
    this.frontalImagePath,
    this.lateralImagePath,
    this.uploadStartedAt,
    this.errorMessage,
    this.latestResults,
    this.previousResults,
  });

  bool get isProcessing =>
      status == UploadStatus.uploading || status == UploadStatus.processing;
  bool get hasCompleted => status == UploadStatus.completed;
  bool get hasFailed => status == UploadStatus.failed;
  bool get isIdle => status == UploadStatus.idle;

  // ✅ NUEVO: Saber si hay datos previos
  bool get hasPreviousData => previousResults != null;

  factory PhotoUploadState.fromJson(Map<String, dynamic> json) {
    return PhotoUploadState(
      status: UploadStatus.values[json['status'] ?? 0],
      frontalImagePath: json['frontalImagePath'],
      lateralImagePath: json['lateralImagePath'],
      uploadStartedAt: json['uploadStartedAt'] != null
          ? DateTime.parse(json['uploadStartedAt'])
          : null,
      errorMessage: json['errorMessage'],
      latestResults: json['latestResults'],
      previousResults: json['previousResults'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status.index,
      'frontalImagePath': frontalImagePath,
      'lateralImagePath': lateralImagePath,
      'uploadStartedAt': uploadStartedAt?.toIso8601String(),
      'errorMessage': errorMessage,
      'latestResults': latestResults,
      'previousResults': previousResults,
    };
  }

  PhotoUploadState copyWith({
    UploadStatus? status,
    String? frontalImagePath,
    String? lateralImagePath,
    DateTime? uploadStartedAt,
    String? errorMessage,
    Map<String, dynamic>? latestResults,
    Map<String, dynamic>? previousResults,
  }) {
    return PhotoUploadState(
      status: status ?? this.status,
      frontalImagePath: frontalImagePath ?? this.frontalImagePath,
      lateralImagePath: lateralImagePath ?? this.lateralImagePath,
      uploadStartedAt: uploadStartedAt ?? this.uploadStartedAt,
      errorMessage: errorMessage ?? this.errorMessage,
      latestResults: latestResults ?? this.latestResults,
      previousResults: previousResults ?? this.previousResults,
    );
  }
}
