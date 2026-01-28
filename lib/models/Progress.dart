// lib/models/progress_models.dart

class ProgressMetric {
  final int id;
  final String tipo; // 'peso' o 'grasa_corporal'
  final double valor;
  final DateTime fecha;
  final String? unidad; // 'kg', 'lbs', '%'

  ProgressMetric({
    required this.id,
    required this.tipo,
    required this.valor,
    required this.fecha,
    this.unidad,
  });

  factory ProgressMetric.fromJson(Map<String, dynamic> json) {
    return ProgressMetric(
      id: json['id'] as int,
      tipo: json['tipo'] as String,
      valor: (json['valor'] as num).toDouble(),
      fecha: DateTime.parse(json['fecha'] as String),
      unidad: json['unidad'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipo': tipo,
      'valor': valor,
      'fecha': fecha.toIso8601String(),
      'unidad': unidad,
    };
  }
}

class ProgressResponse {
  final List<ProgressMetric> peso;
  final List<ProgressMetric> grasaCorporal;
  final DateTime? fechaInicio;
  final DateTime? fechaFin;

  ProgressResponse({
    required this.peso,
    required this.grasaCorporal,
    this.fechaInicio,
    this.fechaFin,
  });

  factory ProgressResponse.fromJson(Map<String, dynamic> json) {
    List<ProgressMetric> parseMetrics(List<dynamic>? list) {
      if (list == null) return [];
      return list.map((item) => ProgressMetric.fromJson(item)).toList();
    }

    return ProgressResponse(
      peso: parseMetrics(json['peso']),
      grasaCorporal: parseMetrics(json['grasa_corporal']),
      fechaInicio: json['fecha_inicio'] != null
          ? DateTime.parse(json['fecha_inicio'])
          : null,
      fechaFin:
          json['fecha_fin'] != null ? DateTime.parse(json['fecha_fin']) : null,
    );
  }
}

// Filtros para las peticiones
class ProgressFilter {
  final DateTime? fechaInicio;
  final DateTime? fechaFin;
  final String? periodo; // 'semanal', 'mensual', 'anual'
  final String? unidad; // 'kg', 'lbs', '%'

  ProgressFilter({
    this.fechaInicio,
    this.fechaFin,
    this.periodo,
    this.unidad,
  });

  Map<String, String> toQueryParameters() {
    final params = <String, String>{};

    if (fechaInicio != null) {
      params['fecha_inicio'] = fechaInicio!.toIso8601String().split('T')[0];
    }
    if (fechaFin != null) {
      params['fecha_fin'] = fechaFin!.toIso8601String().split('T')[0];
    }
    if (periodo != null) {
      params['periodo'] = periodo!;
    }
    if (unidad != null) {
      params['unidad'] = unidad!;
    }

    return params;
  }

  ProgressFilter copyWith({
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? periodo,
    String? unidad,
  }) {
    return ProgressFilter(
      fechaInicio: fechaInicio ?? this.fechaInicio,
      fechaFin: fechaFin ?? this.fechaFin,
      periodo: periodo ?? this.periodo,
      unidad: unidad ?? this.unidad,
    );
  }
}
