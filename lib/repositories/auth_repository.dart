import 'package:adipix/services/api_service.dart';

class AuthRepository {
  // Login o registro de estudiante
  static Future<ApiResponse<Map<String, dynamic>>> register({
    required String email,
    required String password,
    required String name,
    required String telefono,
    required Map<String, dynamic> additionalData,
  }) async {
    // Construimos el body final aquí, en el repositorio
    final Map<String, dynamic> body = {
      'usuario': email,
      'password': password,
      'nombre': name,
      'telefono': telefono,
      'correo': email, // Tu lógica usa email como correo
      'alias': name, // Tu lógica usa name como alias

      // Fusionamos los datos adicionales (peso, altura, etc.)
      ...additionalData,
    };

    return ApiService.request<Map<String, dynamic>>(
      endpoint: 'register',
      method: 'POST',
      body: body,
      fromJson: (json) => json as Map<String, dynamic>,
    );
  }

  // Login tradicional
  static Future<ApiResponse<Map<String, dynamic>>> login({
    required String usuario,
    required String password,
  }) async {
    return ApiService.request<Map<String, dynamic>>(
      endpoint: "login",
      method: 'POST',
      body: {
        'usuario': usuario,
        'password': password,
      },
      fromJson: (json) => json as Map<String, dynamic>,
    );
  }

  // Cerrar sesión
  static Future<ApiResponse<void>> logout() async {
    return ApiService.request<void>(endpoint: 'logout', method: 'POST');
  }
}
