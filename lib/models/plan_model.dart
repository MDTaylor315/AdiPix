// lib/models/plan_model.dart
import 'dart:convert';

class PlanResponse {
  final Reply reply;

  PlanResponse({required this.reply});

  factory PlanResponse.fromJson(Map<String, dynamic> json) {
    final replyData = json['reply'];
    Map<String, dynamic> replyMap;

    if (replyData is String) {
      try {
        String jsonContent = replyData;
        final startIndex = jsonContent.indexOf('{');
        final endIndex = jsonContent.lastIndexOf('}');
        if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
          jsonContent = jsonContent.substring(startIndex, endIndex + 1);
        } else {
          throw FormatException(
              "No se encontró un objeto JSON válido dentro del String.");
        }
        replyMap = jsonDecode(jsonContent) as Map<String, dynamic>;
      } catch (e) {
        print('ERROR AL PROCESAR EL STRING DE REPLY: $e');
        print('--- STRING PROBLEMÁTICO: $replyData ---');
        replyMap = {};
      }
    } else if (replyData is Map<String, dynamic>) {
      replyMap = replyData;
    } else {
      replyMap = {};
    }

    return PlanResponse(
      reply: Reply.fromJson(replyMap),
    );
  }

  Map<String, dynamic> toJson() {
    return {'reply': reply.toJson()};
  }
}

class Reply {
  final String fechaInicio;
  final String fechaFin;
  final String descripcion;
  final int calMantenimiento;
  final int pasosDiarios;
  final PlanNutricional planNutricional;
  final PlanDeportivo planDeportivo;

  Reply({
    required this.fechaInicio,
    required this.fechaFin,
    required this.descripcion,
    required this.calMantenimiento,
    required this.pasosDiarios,
    required this.planNutricional,
    required this.planDeportivo,
  });

  factory Reply.fromJson(Map<String, dynamic> json) {
    return Reply(
      fechaInicio:
          json['fechaInicio']?.toString() ?? DateTime.now().toIso8601String(),
      fechaFin:
          json['fechaFin']?.toString() ?? DateTime.now().toIso8601String(),
      descripcion: json['descripcion']?.toString() ?? 'Plan personalizado',
      calMantenimiento: parseInt(json['calMantenimiento']),
      pasosDiarios: parseInt(json['pasosDiarios']),
      planNutricional: PlanNutricional.fromJson(json['planNutricional'] ?? {}),
      planDeportivo: PlanDeportivo.fromJson(json['planDeportivo'] ?? {}),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'fechaInicio': fechaInicio,
      'fechaFin': fechaFin,
      'descripcion': descripcion,
      'calMantenimiento': calMantenimiento,
      'pasosDiarios': pasosDiarios,
      'planNutricional': planNutricional.toJson(),
      'planDeportivo': planDeportivo.toJson(),
    };
  }
}

class PlanNutricional {
  final int calMantenimiento;
  final int cantComidas;
  final List<ComidaPlan> comidasPlan;

  PlanNutricional({
    required this.calMantenimiento,
    required this.cantComidas,
    required this.comidasPlan,
  });

  factory PlanNutricional.fromJson(Map<String, dynamic> json) {
    var comidasList =
        (json['comidasPlan'] ?? json['comidaPlan']) as List<dynamic>? ?? [];
    return PlanNutricional(
      calMantenimiento: parseInt(json['calMantenimiento']),
      cantComidas: parseInt(json['cantComidas']),
      comidasPlan: comidasList.map((e) => ComidaPlan.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'calMantenimiento': calMantenimiento,
      'cantComidas': cantComidas,
      'comidaPlan': comidasPlan.map((e) => e.toJson()).toList(),
    };
  }
}

class ComidaPlan {
  final String descripcion;
  final List<int> diasSemana;
  final int ordenComida;
  final String horaComida;
  final List<Comida> comidas;

  ComidaPlan({
    required this.descripcion,
    required this.diasSemana,
    required this.ordenComida,
    required this.horaComida,
    required this.comidas,
  });

  factory ComidaPlan.fromJson(Map<String, dynamic> json) {
    final diasData = json['diaSemana'];
    List<int> diasFinalList = [];

    if (diasData is String) {
      final cleanString =
          diasData.replaceAll('[', '').replaceAll(']', '').trim();
      if (cleanString.isNotEmpty) {
        diasFinalList = cleanString
            .split(',')
            .map((s) => int.tryParse(s.trim()) ?? 0)
            .toList();
      }
    } else if (diasData is List) {
      diasFinalList = diasData.map((e) => parseInt(e)).toList();
    }

    var comidasList = json['comidas'] as List<dynamic>? ?? [];
    return ComidaPlan(
      descripcion: json['descripcion']?.toString() ?? 'Comida',
      diasSemana: diasFinalList,
      ordenComida: parseInt(json['ordenComida']),
      horaComida: json['horaComida']?.toString() ?? '00:00:00',
      comidas: comidasList.map((e) => Comida.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'descripcion': descripcion,
      'diaSemana': diasSemana,
      'ordenComida': ordenComida,
      'horaComida': horaComida,
      'comidas': comidas.map((e) => e.toJson()).toList(),
    };
  }
}

class Comida {
  final String descripcion;
  final List<Alimento> alimentos;

  Comida({required this.descripcion, required this.alimentos});

  factory Comida.fromJson(Map<String, dynamic> json) {
    var alimentosList = json['alimentos'] as List<dynamic>? ?? [];
    return Comida(
      descripcion: json['descripcion']?.toString() ?? 'Comida',
      alimentos: alimentosList.map((e) => Alimento.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'descripcion': descripcion,
      'alimentos': alimentos.map((e) => e.toJson()).toList(),
    };
  }
}

class Alimento {
  final String descripcion;
  final String unidad;
  final double cantidad;
  final double cantidadComida;
  final int cal;
  final int prot;
  final int grasas;
  final int carb;

  Alimento({
    required this.descripcion,
    required this.unidad,
    required this.cantidad,
    required this.cantidadComida,
    required this.cal,
    required this.prot,
    required this.grasas,
    required this.carb,
  });

  factory Alimento.fromJson(Map<String, dynamic> json) {
    return Alimento(
      descripcion: json['descripcion']?.toString() ?? '',
      unidad: json['unidad']?.toString() ?? '',
      cantidad: parseDouble(json['cantidad']),
      cantidadComida: parseDouble(json['cantidadComida']),
      cal: parseInt(json['cal']),
      prot: parseInt(json['prot']),
      grasas: parseInt(json['grasas']),
      carb: parseInt(json['carb']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'descripcion': descripcion,
      'unidad': unidad,
      'cantidad': cantidad,
      'cantidadComida': cantidadComida,
      'cal': cal,
      'prot': prot,
      'grasas': grasas,
      'carb': carb,
    };
  }
}

class PlanDeportivo {
  final int pasosDiarios;
  final int vecesSem;
  final int seriesTot;
  final List<RutinaPlan> planRutinas;

  PlanDeportivo({
    required this.pasosDiarios,
    required this.vecesSem,
    required this.seriesTot,
    required this.planRutinas,
  });

  factory PlanDeportivo.fromJson(Map<String, dynamic> json) {
    var rutinasList = json['planRutinas'] as List<dynamic>? ?? [];
    print('Rutinas List: $rutinasList');
    return PlanDeportivo(
      pasosDiarios: parseInt(json['pasosDiarios']),
      vecesSem: parseInt(json['vecesSem']),
      seriesTot: parseInt(json['seriesTot']),
      planRutinas: rutinasList.map((e) => RutinaPlan.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pasosDiarios': pasosDiarios,
      'vecesSem': vecesSem,
      'seriesTot': seriesTot,
      'planRutinas': planRutinas.map((e) => e.toJson()).toList(),
    };
  }
}

class RutinaPlan {
  final String descripcion;
  final List<int> diaSemana;
  final int ordenSemana;
  final String horaEntrenamiento;
  final List<EjercicioPlan> ejerciciosPlan;

  RutinaPlan({
    required this.descripcion,
    required this.diaSemana,
    required this.ordenSemana,
    required this.horaEntrenamiento,
    required this.ejerciciosPlan,
  });

  factory RutinaPlan.fromJson(Map<String, dynamic> json) {
    final diasData = json['diaSemana'];
    List<int> diasList = [];

    if (diasData is String) {
      final cleanString =
          diasData.replaceAll('[', '').replaceAll(']', '').trim();

      if (cleanString.isNotEmpty) {
        diasList = cleanString
            .split(',')
            .map((s) => int.tryParse(s.trim()) ?? 0)
            .toList();
      }
    } else if (diasData is List) {
      diasList = diasData.map((e) => parseInt(e)).toList();
    }

    var ejerciciosList = json['ejercicioPlan'] as List<dynamic>? ?? [];
    return RutinaPlan(
      descripcion: json['descripcion']?.toString() ?? 'Rutina',
      diaSemana: diasList.map((e) => parseInt(e)).toList(),
      ordenSemana: parseInt(json['ordenSemana']),
      horaEntrenamiento: json['horaEntrenamiento']?.toString() ?? '00:00:00',
      ejerciciosPlan:
          ejerciciosList.map((e) => EjercicioPlan.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'descripcion': descripcion,
      'diaSemana': diaSemana,
      'ordenSemana': ordenSemana,
      'horaEntrenamiento': horaEntrenamiento,
      'ejercicioPlan': ejerciciosPlan.map((e) => e.toJson()).toList(),
    };
  }
}

class EjercicioPlan {
  final String descripcion;
  final int cantSeries;
  final int cantEjercicios;
  final List<Ejercicio> ejercicios;

  EjercicioPlan({
    required this.descripcion,
    required this.cantSeries,
    required this.cantEjercicios,
    required this.ejercicios,
  });

  factory EjercicioPlan.fromJson(Map<String, dynamic> json) {
    var ejerciciosList = json['ejercicios'] as List<dynamic>? ?? [];
    return EjercicioPlan(
      descripcion: json['descripcion']?.toString() ?? 'Ejercicio',
      cantSeries: parseInt(json['cantSeries']),
      cantEjercicios: parseInt(json['cantEjercicios']),
      ejercicios: ejerciciosList.map((e) => Ejercicio.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'descripcion': descripcion,
      'cantSeries': cantSeries,
      'cantEjercicios': cantEjercicios,
      'ejercicios': ejercicios.map((e) => e.toJson()).toList(),
    };
  }
}

class Ejercicio {
  final String nombreEj;
  final int cantSeries;
  final int ordenEjercicio;
  final List<VarianteEjercicio> variantes; // <--- Nueva lista

  Ejercicio({
    required this.nombreEj,
    required this.cantSeries,
    required this.ordenEjercicio,
    required this.variantes,
  });

  factory Ejercicio.fromJson(Map<String, dynamic> json) {
    var variantesList = json['variantes'] as List<dynamic>? ?? [];
    return Ejercicio(
      nombreEj: json['nombreEj']?.toString() ?? '',
      cantSeries: parseInt(json['cantSeries']),
      ordenEjercicio: parseInt(json['ordenEjercicio']),
      variantes:
          variantesList.map((e) => VarianteEjercicio.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nombreEj': nombreEj,
      'cantSeries': cantSeries,
      'ordenEjercicio': ordenEjercicio,
      'variantes': variantes.map((e) => e.toJson()).toList(),
    };
  }
}

class MediaEjercicio {
  final String tipo;
  final String url;
  final String angulo;

  MediaEjercicio({
    required this.tipo,
    required this.url,
    required this.angulo,
  });

  factory MediaEjercicio.fromJson(Map<String, dynamic> json) {
    return MediaEjercicio(
      tipo: json['tipo']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      angulo: json['angulo']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'tipo': tipo,
      'url': url,
      'angulo': angulo,
    };
  }
}

class VarianteEjercicio {
  final String variante;
  final List<MediaEjercicio> media;

  VarianteEjercicio({
    required this.variante,
    required this.media,
  });

  factory VarianteEjercicio.fromJson(Map<String, dynamic> json) {
    var mediaList = json['media'] as List<dynamic>? ?? [];
    return VarianteEjercicio(
      variante: json['variante']?.toString() ?? '',
      media: mediaList.map((e) => MediaEjercicio.fromJson(e)).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'variante': variante,
      'media': media.map((e) => e.toJson()).toList(),
    };
  }
}

// --- Funciones de Ayuda ---
int parseInt(dynamic value) {
  if (value == null) return 0;
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) {
    return int.tryParse(value) ?? 0;
  }
  return 0;
}

double parseDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  if (value is String) {
    return double.tryParse(value) ?? 0.0;
  }
  return 0.0;
}
