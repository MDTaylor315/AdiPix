// lib/models/Usuario.dart

import 'package:flutter/foundation.dart';

class Usuario {
  final int id;
  final String email;
  final String name;
  final String? telefono;
  final bool isFirstSession;
  final String accessToken;
  final String? refreshToken;

  // ✅ NUEVOS: Datos adicionales del usuario
  final String? alias;
  final String? fotoPerfil;
  final String? apellido;
  final String? sexo;
  final double? peso;
  final double? altura;
  final DateTime? fechaNacimiento;
  final String? correo;

  // ✅ NUEVO: Campos del sistema (si los necesitas)
  final double? sisAltura;
  final double? sisPeso;

  Usuario({
    required this.id,
    required this.email,
    required this.name,
    this.telefono,
    required this.isFirstSession,
    required this.accessToken,
    this.refreshToken,
    this.alias,
    this.fotoPerfil,
    this.apellido,
    this.sexo,
    this.peso,
    this.altura,
    this.fechaNacimiento,
    this.correo,
    this.sisAltura,
    this.sisPeso,
  });

  // ✅ fromJson - Parsear desde la respuesta de tu API
  factory Usuario.fromJson(Map<String, dynamic> json) {
    // El JSON viene con esta estructura:
    // {
    //   "usuario": { ... },
    //   "access_token": "...",
    //   "first_session": false
    // }

    final usuarioData = json['usuario'] as Map<String, dynamic>;
    final personaData = usuarioData['persona'] as Map<String, dynamic>?;
    print("usuario data 1 $usuarioData");
    print("json data 1 $json");

    return Usuario(
      id: usuarioData['idusuario'] as int,
      email: usuarioData['usuario'] as String,
      name: personaData?['nombre'] ?? '',
      apellido: personaData?['apellido'],
      telefono: personaData?['telefono'],
      correo: personaData?['correo'],
      isFirstSession: json['first_session'] ?? false,
      accessToken: json['access_token'] ?? '',
      refreshToken: null, // Tu API no devuelve refresh token

      // ✅ Datos adicionales
      alias: usuarioData['alias'],
      fotoPerfil: usuarioData['fotoperfil'],
      sexo: personaData?['sexo'],
      peso: _parseDouble(personaData?['peso']),
      altura: _parseDouble(personaData?['altura']),
      sisAltura: _parseDouble(personaData?['sisAltura']),
      sisPeso: _parseDouble(personaData?['sisPeso']),
      fechaNacimiento: _parseDate(personaData?['fechanacimiento']),
    );
  }

  // ✅ Helper para parsear doubles (pueden venir como null, int o string)
  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      final parsed = double.tryParse(value);
      return parsed;
    }
    return null;
  }

  // ✅ Helper para parsear fechas
  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        debugPrint('Error parseando fecha: $value');
        return null;
      }
    }
    return null;
  }

  // ✅ toJson - Convertir a JSON para guardar en storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'apellido': apellido,
      'telefono': telefono,
      'correo': correo,
      'isFirstSession': isFirstSession,
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'alias': alias,
      'fotoPerfil': fotoPerfil,
      'sexo': sexo,
      'peso': peso,
      'altura': altura,
      'sisAltura': sisAltura,
      'sisPeso': sisPeso,
      'fechaNacimiento': fechaNacimiento?.toIso8601String(),
    };
  }

  // ✅ copyWith - Para actualizar inmutablemente
  Usuario copyWith({
    int? id,
    String? email,
    String? name,
    String? apellido,
    String? telefono,
    String? correo,
    bool? isFirstSession,
    String? accessToken,
    String? refreshToken,
    String? alias,
    String? fotoPerfil,
    String? sexo,
    double? peso,
    double? altura,
    double? sisAltura,
    double? sisPeso,
    DateTime? fechaNacimiento,
  }) {
    return Usuario(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      apellido: apellido ?? this.apellido,
      telefono: telefono ?? this.telefono,
      correo: correo ?? this.correo,
      isFirstSession: isFirstSession ?? this.isFirstSession,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      alias: alias ?? this.alias,
      fotoPerfil: fotoPerfil ?? this.fotoPerfil,
      sexo: sexo ?? this.sexo,
      peso: peso ?? this.peso,
      altura: altura ?? this.altura,
      sisAltura: sisAltura ?? this.sisAltura,
      sisPeso: sisPeso ?? this.sisPeso,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
    );
  }

  // ✅ Getters útiles
  String get nombreCompleto => '$name ${apellido ?? ''}'.trim();

  int? get edad {
    if (fechaNacimiento == null) return null;
    final now = DateTime.now();
    int age = now.year - fechaNacimiento!.year;
    if (now.month < fechaNacimiento!.month ||
        (now.month == fechaNacimiento!.month &&
            now.day < fechaNacimiento!.day)) {
      age--;
    }
    return age;
  }

  bool get hasCompletedProfile {
    return peso != null &&
        altura != null &&
        sexo != null &&
        fechaNacimiento != null;
  }
}
