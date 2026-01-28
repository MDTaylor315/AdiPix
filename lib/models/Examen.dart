// lib/models/examen.dart

class Examen {
  final int idExamen;
  final int edad;
  final double peso;
  final double altura;
  final String? imgFrontal;
  final String? imgLateral;
  final int idUsuario;
  final int sisPeso;
  final int sisAltura;
  final DateTime fechaRealizada;

  Examen({
    required this.idExamen,
    required this.edad,
    required this.peso,
    required this.altura,
    this.imgFrontal,
    this.imgLateral,
    required this.idUsuario,
    required this.sisPeso,
    required this.sisAltura,
    required this.fechaRealizada,
  });

  factory Examen.fromJson(Map<String, dynamic> json) {
    return Examen(
      idExamen: json['idexamen'] as int,
      edad: json['edad'] as int,
      peso: _parseDouble(json['peso']),
      altura: _parseDouble(json['altura']),
      imgFrontal: json['imgfrontal'],
      imgLateral: json['imglateral'],
      idUsuario: json['idusuario'] as int,
      sisPeso: json['sisPeso'] as int,
      sisAltura: json['sisAltura'] as int,
      fechaRealizada: DateTime.parse(json['fechaRealizada'] as String),
    );
  }

  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  // ✅ Getter para verificar si tiene imágenes
  bool get hasImages => imgFrontal != null && imgLateral != null;

  // ✅ Getter para fecha formateada
  String get fechaFormateada {
    final meses = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre'
    ];
    return '${fechaRealizada.day} de ${meses[fechaRealizada.month - 1]}, ${fechaRealizada.year}';
  }

  // ✅ Getter para nombre del sistema de peso
  String get sistemaPeso {
    switch (sisPeso) {
      case 1:
        return 'kg';
      case 2:
        return 'lb';
      case 3:
        return 'kg'; // Por defecto
      default:
        return 'kg';
    }
  }

  // ✅ Getter para nombre del sistema de altura
  String get sistemaAltura {
    switch (sisAltura) {
      case 1:
        return 'cm';
      case 2:
        return 'ft';
      default:
        return 'cm';
    }
  }
}
