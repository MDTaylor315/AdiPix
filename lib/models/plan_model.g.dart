/*
// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plan_model.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class PlanResponseAdapter extends TypeAdapter<PlanResponse> {
  @override
  final int typeId = 0;

  @override
  PlanResponse read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlanResponse(
      reply: fields[0] as Reply,
    );
  }

  @override
  void write(BinaryWriter writer, PlanResponse obj) {
    writer
      ..writeByte(1)
      ..writeByte(0)
      ..write(obj.reply);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanResponseAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ReplyAdapter extends TypeAdapter<Reply> {
  @override
  final int typeId = 1;

  @override
  Reply read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Reply(
      fechaInicio: fields[0] as String,
      fechaFin: fields[1] as String,
      descripcion: fields[2] as String,
      calMantenimiento: fields[3] as int,
      pasosDiarios: fields[4] as int,
      planNutricional: fields[5] as PlanNutricional,
      planDeportivo: fields[6] as PlanDeportivo,
    );
  }

  @override
  void write(BinaryWriter writer, Reply obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.fechaInicio)
      ..writeByte(1)
      ..write(obj.fechaFin)
      ..writeByte(2)
      ..write(obj.descripcion)
      ..writeByte(3)
      ..write(obj.calMantenimiento)
      ..writeByte(4)
      ..write(obj.pasosDiarios)
      ..writeByte(5)
      ..write(obj.planNutricional)
      ..writeByte(6)
      ..write(obj.planDeportivo);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReplyAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlanNutricionalAdapter extends TypeAdapter<PlanNutricional> {
  @override
  final int typeId = 2;

  @override
  PlanNutricional read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlanNutricional(
      calMantenimiento: fields[0] as int,
      cantComidas: fields[1] as int,
      comidasPlan: (fields[2] as List).cast<ComidaPlan>(),
    );
  }

  @override
  void write(BinaryWriter writer, PlanNutricional obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.calMantenimiento)
      ..writeByte(1)
      ..write(obj.cantComidas)
      ..writeByte(2)
      ..write(obj.comidasPlan);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanNutricionalAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ComidaPlanAdapter extends TypeAdapter<ComidaPlan> {
  @override
  final int typeId = 3;

  @override
  ComidaPlan read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ComidaPlan(
      descripcion: fields[0] as String,
      diasSemana: (fields[1] as List).cast<int>(),
      ordenComida: fields[2] as int,
      horaComida: fields[3] as String,
      comidas: (fields[4] as List).cast<Comida>(),
    );
  }

  @override
  void write(BinaryWriter writer, ComidaPlan obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.descripcion)
      ..writeByte(1)
      ..write(obj.diasSemana)
      ..writeByte(2)
      ..write(obj.ordenComida)
      ..writeByte(3)
      ..write(obj.horaComida)
      ..writeByte(4)
      ..write(obj.comidas);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComidaPlanAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class ComidaAdapter extends TypeAdapter<Comida> {
  @override
  final int typeId = 4;

  @override
  Comida read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Comida(
      descripcion: fields[0] as String,
      alimentos: (fields[1] as List).cast<Alimento>(),
    );
  }

  @override
  void write(BinaryWriter writer, Comida obj) {
    writer
      ..writeByte(2)
      ..writeByte(0)
      ..write(obj.descripcion)
      ..writeByte(1)
      ..write(obj.alimentos);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComidaAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class AlimentoAdapter extends TypeAdapter<Alimento> {
  @override
  final int typeId = 5;

  @override
  Alimento read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Alimento(
      descripcion: fields[0] as String,
      unidad: fields[1] as String,
      cantidad: fields[2] as double,
      cantidadComida: fields[3] as double,
      cal: fields[4] as int,
      prot: fields[5] as int,
      grasas: fields[6] as int,
      carb: fields[7] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Alimento obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.descripcion)
      ..writeByte(1)
      ..write(obj.unidad)
      ..writeByte(2)
      ..write(obj.cantidad)
      ..writeByte(3)
      ..write(obj.cantidadComida)
      ..writeByte(4)
      ..write(obj.cal)
      ..writeByte(5)
      ..write(obj.prot)
      ..writeByte(6)
      ..write(obj.grasas)
      ..writeByte(7)
      ..write(obj.carb);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AlimentoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class PlanDeportivoAdapter extends TypeAdapter<PlanDeportivo> {
  @override
  final int typeId = 6;

  @override
  PlanDeportivo read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PlanDeportivo(
      pasosDiarios: fields[0] as int,
      vecesSem: fields[1] as int,
      seriesTot: fields[2] as int,
      planRutinas: (fields[3] as List).cast<RutinaPlan>(),
    );
  }

  @override
  void write(BinaryWriter writer, PlanDeportivo obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.pasosDiarios)
      ..writeByte(1)
      ..write(obj.vecesSem)
      ..writeByte(2)
      ..write(obj.seriesTot)
      ..writeByte(3)
      ..write(obj.planRutinas);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanDeportivoAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class RutinaPlanAdapter extends TypeAdapter<RutinaPlan> {
  @override
  final int typeId = 7;

  @override
  RutinaPlan read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RutinaPlan(
      descripcion: fields[0] as String,
      diaSemana: (fields[1] as List).cast<int>(),
      ordenSemana: fields[2] as int,
      horaEntrenamiento: fields[3] as String,
      ejerciciosPlan: (fields[4] as List).cast<EjercicioPlan>(),
    );
  }

  @override
  void write(BinaryWriter writer, RutinaPlan obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.descripcion)
      ..writeByte(1)
      ..write(obj.diaSemana)
      ..writeByte(2)
      ..write(obj.ordenSemana)
      ..writeByte(3)
      ..write(obj.horaEntrenamiento)
      ..writeByte(4)
      ..write(obj.ejerciciosPlan);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RutinaPlanAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class EjercicioPlanAdapter extends TypeAdapter<EjercicioPlan> {
  @override
  final int typeId = 8;

  @override
  EjercicioPlan read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return EjercicioPlan(
      descripcion: fields[0] as String,
      cantSeries: fields[1] as int,
      cantEjercicios: fields[2] as int,
      ejercicios: (fields[3] as List).cast<Ejercicio>(),
    );
  }

  @override
  void write(BinaryWriter writer, EjercicioPlan obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.descripcion)
      ..writeByte(1)
      ..write(obj.cantSeries)
      ..writeByte(2)
      ..write(obj.cantEjercicios)
      ..writeByte(3)
      ..write(obj.ejercicios);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EjercicioPlanAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

class EjercicioAdapter extends TypeAdapter<Ejercicio> {
  @override
  final int typeId = 9;

  @override
  Ejercicio read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return Ejercicio(
      nombreEj: fields[0] as String,
      cantSeries: fields[1] as int,
      ordenEjercicio: fields[2] as int,
    );
  }

  @override
  void write(BinaryWriter writer, Ejercicio obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.nombreEj)
      ..writeByte(1)
      ..write(obj.cantSeries)
      ..writeByte(2)
      ..write(obj.ordenEjercicio);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EjercicioAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}

*/
