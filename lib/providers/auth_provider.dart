// lib/providers/auth_provider.dart

import 'package:adipix/repositories/auth_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import '../models/Usuario.dart';
import '../services/api_service.dart';

class AuthService extends ChangeNotifier {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  static const String _userDataKey = 'user_data';

  Usuario? _user;
  bool _isLoading = false;
  String? _error;
  bool _isInitialized = false;

  // Getters
  Usuario? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  bool get isInitialized => _isInitialized;
  String? get accessToken => _user?.accessToken;
  String? get refreshToken => _user?.refreshToken;

  AuthService() {
    _init();
  }

  Future<void> _init() async {
    try {
      await _loadUserFromStorage();
    } catch (e) {
      debugPrint('❌ Error initializing AuthService: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  // ✅ MODIFICADO: Cargar TODO el usuario desde storage
  // En auth_provider.dart

  // En auth_provider.dart

  Future<void> _loadUserFromStorage() async {
    try {
      final userJson = await _storage.read(key: _userDataKey);

      if (userJson != null) {
        final userMap = json.decode(userJson) as Map<String, dynamic>;

        // ✅ Reconstruir el usuario desde el JSON guardado
        _user = Usuario(
          id: userMap['id'] as int,
          email: userMap['email'] as String,
          name: userMap['name'] as String,
          apellido: userMap['apellido'],
          telefono: userMap['telefono'],
          correo: userMap['correo'],
          isFirstSession: false,
          accessToken: userMap['access_token'] ?? '',
          refreshToken: userMap['refresh_token'],
          alias: userMap['alias'],
          fotoPerfil: userMap['fotoPerfil'],
          sexo: userMap['sexo'],
          peso: userMap['peso']?.toDouble(),
          altura: userMap['altura']?.toDouble(),
          sisAltura: userMap['sisAltura']?.toDouble(),
          sisPeso: userMap['sisPeso']?.toDouble(),
          fechaNacimiento: userMap['fechaNacimiento'] != null
              ? DateTime.parse(userMap['fechaNacimiento'])
              : null,
        );

        debugPrint('✅ Usuario cargado desde storage: ${_user?.nombreCompleto}');
        debugPrint('📸 Primera sesión: ${_user?.isFirstSession}');
        notifyListeners();
      } else {
        debugPrint('ℹ️ No hay usuario guardado en storage');
      }
    } catch (e) {
      debugPrint('❌ Error loading user from storage: $e');
      await _clearStorage();
    }
  }

  // ✅ MODIFICADO: Guardar TODO el usuario en storage
  Future<void> _saveUserToStorage() async {
    try {
      if (_user != null) {
        final userJson = json.encode(_user!.toJson());
        await _storage.write(key: _userDataKey, value: userJson);
        debugPrint('✅ Usuario guardado en storage: ${_user?.email}');
      }
    } catch (e) {
      debugPrint('❌ Error saving user to storage: $e');
    }
  }

  Future<void> _clearStorage() async {
    try {
      await _storage.delete(key: _userDataKey);
      debugPrint('✅ Storage limpiado');
    } catch (e) {
      debugPrint('❌ Error clearing storage: $e');
    }
  }

  // ============================================
  // LOGIN
  // ============================================
  Future<ApiResponse<Map<String, dynamic>>> login({
    required String email,
    required String password,
  }) async {
    return await ApiService.request<Map<String, dynamic>>(
      endpoint: 'login',
      method: 'POST',
      body: {
        'usuario': email,
        'password': password,
      },
      fromJson: (json) => json as Map<String, dynamic>,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> verifyMail({
    required String email,
  }) async {
    return await ApiService.request<Map<String, dynamic>>(
      endpoint: 'existe-usuario/$email',
      method: 'GET',
      fromJson: (json) => json as Map<String, dynamic>,
    );
  }

  static Future<ApiResponse<void>> deleteMetric({
    required AuthService authService,
    required int metricId,
    required String tipo, // 'peso' o 'grasa_corporal'
  }) async {
    return await ApiService.authenticatedRequest<void>(
      authService: authService,
      endpoint: 'progress/$tipo/$metricId',
      method: 'DELETE',
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> register({
    required String email,
    required String password,
    required String name,
    required String telefono,
    required Map<String, dynamic> additionalData,
  }) async {
    return AuthRepository.register(
      email: email,
      password: password,
      name: name,
      telefono: telefono,
      additionalData: additionalData,
    );
  }

  // ============================================
  // Guardar usuario desde respuesta exitosa
  // ============================================

  void setUserFromResponse(Map<String, dynamic> responseData) {
    try {
      debugPrint('📥 Respuesta de login: $responseData');

      // ✅ Tu nueva estructura: { success, message, data: { usuario, access_token, ... } }
      final data = responseData as Map<String, dynamic>?;

      if (data == null) {
        throw Exception('No se encontró el campo "data" en la respuesta');
      }

      // ✅ Parsear el usuario (incluye toda la info de persona)
      _user = Usuario.fromJson(data);

      // ✅ Guardar en storage
      _saveUserToStorage();
      _error = null;
      notifyListeners();

      debugPrint('✅ Usuario establecido: ${_user?.nombreCompleto}');
      debugPrint('📧 Email: ${_user?.email}');
      debugPrint('📸 Primera sesión: ${_user?.isFirstSession}');
      debugPrint('👤 Nombre completo: ${_user?.nombreCompleto}');
      debugPrint('🎂 Edad: ${_user?.edad ?? "No especificada"}');
      debugPrint('⚖️ Peso: ${_user?.peso ?? "No especificado"} kg');
      debugPrint('📏 Altura: ${_user?.altura ?? "No especificada"} cm');
      debugPrint('⚧ Sexo: ${_user?.sexo ?? "No especificado"}');
    } catch (e, stackTrace) {
      debugPrint('❌ Error al establecer usuario desde respuesta: $e');
      debugPrint('Stack trace: $stackTrace');
      _error = 'Error al procesar datos del usuario';
      notifyListeners();
    }
  }

  // ✅ NUEVO: Actualizar isFirstSession después de completar fotos
  Future<void> updateFirstSession(bool isFirstSession) async {
    if (_user != null) {
      _user = _user!.copyWith(isFirstSession: isFirstSession);
      await _saveUserToStorage();
      notifyListeners();
      debugPrint('✅ isFirstSession actualizado a: $isFirstSession');
    }
  }

  // ============================================
  // LOGOUT
  // ============================================
  Future<ApiResponse<void>> logout() async {
    try {
      ApiResponse<void>? response;

      if (_user?.accessToken != null) {
        response = await ApiService.request<void>(
          endpoint: 'logout',
          method: 'POST',
          token: _user!.accessToken,
        );

        if (response.hasError) {
          return response;
        }
      }

      await _clearStorage();
      _user = null;
      _error = null;
      notifyListeners();

      return response ??
          ApiResponse.success(
            description: 'Sesión cerrada correctamente',
            statusCode: 200,
          );
    } catch (e) {
      debugPrint('❌ Error en logout: $e');

      await _clearStorage();
      _user = null;
      _error = null;
      notifyListeners();

      return ApiResponse.error(
        description: 'Error al cerrar sesión en el servidor',
        error: ApiError(
          code: 'LOGOUT_ERROR',
          title:
              'No se pudo notificar al servidor, pero tu sesión local fue cerrada',
          validationErrors: {},
        ),
        statusCode: 500,
      );
    }
  }

  Future<void> altLogout() async {
    try {
      await _clearStorage();
      _user = null;
      _error = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error en logout: $e');

      // Aunque falle el backend, limpiamos localmente
      await _clearStorage();
      _user = null;
      _error = null;
      notifyListeners();

      // Devolvemos error pero indicando que se limpió localmente
    }
  }

  // ============================================
  // REFRESH TOKEN
  // ============================================
  Future<bool> refreshUserToken() async {
    if (_user?.refreshToken == null) {
      debugPrint('⚠️ No hay refresh token disponible');
      return false;
    }

    try {
      final response = await ApiService.request<Map<String, dynamic>>(
        endpoint: 'auth/refresh',
        method: 'POST',
        body: {
          'refresh_token': _user!.refreshToken,
        },
        fromJson: (json) => json as Map<String, dynamic>,
      );

      if (response.isSuccess && response.data != null) {
        final newAccessToken = response.data!['access_token'] as String?;
        final newRefreshToken = response.data!['refresh_token'] as String?;

        if (newAccessToken != null) {
          await updateUserToken(
            newAccessToken,
            newRefreshToken: newRefreshToken,
          );
          debugPrint('✅ Token refrescado exitosamente');
          return true;
        }
      }

      debugPrint('❌ Falló el refresh token');
      await logout();
      return false;
    } catch (e) {
      debugPrint('❌ Error refrescando token: $e');
      await logout();
      return false;
    }
  }

  // ============================================
  // MÉTODOS AUXILIARES
  // ============================================

  void updateUser(Usuario newUser) {
    _user = newUser;
    _saveUserToStorage();
    notifyListeners();
  }

  Future<void> updateUserToken(
    String newAccessToken, {
    String? newRefreshToken,
  }) async {
    if (_user != null) {
      _user = _user!.copyWith(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken ?? _user!.refreshToken,
      );
      await _saveUserToStorage();
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
