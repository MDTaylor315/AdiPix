// api_service.dart - Versión actualizada para el nuevo formato de respuesta
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../providers/auth_provider.dart';
import 'package:path/path.dart' as p;
import 'package:connectivity_plus/connectivity_plus.dart'; // ✅ AGREGADO

// ✅ NUEVO: Modelo para el formato de respuesta de tu API
class ApiResponse<T> {
  final String description;
  final T? data;
  final ApiError? error;
  final int? statusCode;

  ApiResponse._({
    required this.description,
    this.data,
    this.error,
    this.statusCode,
  });

  // ✅ MODIFICADO: 'isSuccess' ahora solo depende de si 'error' es nulo.
  // 'fromJson' se encarga de crear el 'error' si (statusCode != 2xx) O (success == false)
  bool get isSuccess => error == null;
  bool get hasError => error != null;

  factory ApiResponse.success({
    required String description,
    T? data,
    int? statusCode,
  }) {
    return ApiResponse._(
      description: description,
      data: data,
      statusCode: statusCode,
    );
  }

  factory ApiResponse.error({
    required String description,
    required ApiError error,
    int? statusCode,
  }) {
    return ApiResponse._(
      description: description,
      error: error,
      statusCode: statusCode,
    );
  }

  // ✅✅ ¡CAMBIO PRINCIPAL AQUÍ! ✅✅
  // Maneja éxito (2xx + data), error HTTP (4xx/5xx) y error lógico (200 + success:false)
  factory ApiResponse.fromJson(
      Map<String, dynamic> json, T Function(dynamic)? fromJsonT, int statusCode,
      {String? endpoint}) {
    void printLongString(String text) {
      final pattern = RegExp('.{1,800}'); // Divide cada 800 caracteres
      pattern.allMatches(text).forEach((match) => print(match.group(0)));
    }

    printLongString("$endpoint ApiResponse json $json");

    // --- Lógica de éxito/error unificada ---
    final bool isHttpSuccess = statusCode >= 200 && statusCode < 300;

    // Asumimos 'true' si el campo 'success' no viene (para endpoints que no lo usan).
    final bool isApiSuccess = json['success'] ?? true;

    ApiError? apiError;
    T? data;
    String description;

    if (isHttpSuccess && isApiSuccess) {
      // --- ÉXITO REAL ---

      description = (json['description'] as String?) ??
          json['message'] ??
          'Operación exitosa';

      // ✅ --- ESTA ES LA LÓGICA CORREGIDA ---
      if (fromJsonT != null) {
        // Si se proveyó un parser...
        if (json['data'] != null) {
          // ...y SÍ existe la llave 'data', pasamos 'data'.
          // (Esto mantiene la compatibilidad con tus otros endpoints)
          data = fromJsonT(json['data']);
        } else {
          // ...y NO existe 'data', pasamos el JSON COMPLETO.
          // (Esto soluciona el problema de 'evaluacion/registrar')
          data = fromJsonT(json);
        }
      } else {
        // Si NO se proveyó un parser, intentamos obtener 'data' como fallback.
        data = json['data'] as T?;
      }
      // ✅ --- FIN DE LA LÓGICA CORREGIDA ---

      apiError = null;
    } else {
      // --- FALLO ---
      data = null;
      apiError = ApiError.fromJson(json);
      description = apiError.title;
    }

    return ApiResponse._(
      description: description,
      data: data,
      error: apiError,
      statusCode: statusCode,
    );
  }
}

// ✅ NUEVO: Modelo para errores
// ✅ MODELO DE ERROR ACTUALIZADO
class ApiError {
  /// El código de error de la API (ej: "422", "AUTH_FAILED")
  final String code;

  /// El mensaje general del error (ej: "Error de validación en los datos enviados")
  final String title;

  /// Mapa de errores de validación (ej: {"usuario": ["El usuario ya existe"]})
  final Map<String, List<String>> validationErrors;

  ApiError({
    required this.code,
    required this.title,
    required this.validationErrors,
  });

  // en api_service.dart
  factory ApiError.fromJson(Map<String, dynamic> json) {
    // 1. Parsear el mapa de errores de validación (el campo 'description' en tu JSON)
    final Map<String, List<String>> errors = {};
    if (json['description'] != null && json['description'] is Map) {
      final descriptionMap = json['description'] as Map<String, dynamic>;

      descriptionMap.forEach((key, value) {
        if (value is List) {
          errors[key] = value.map((e) => e.toString()).toList();
        }
      });
    }

    // 2. 'message' en tu JSON es nuestro título general (default)
    String title = json['error'] ?? json['message'] ?? 'Error desconocido';

    // --- ✅ NUEVA LÓGICA PARA EXTRAER 'detail' ---
    // Revisa si el campo 'error' existe y es un string
    if (json['error'] != null && json['error'] is String) {
      final String errorString = json['error'] as String;

      // Intenta encontrar el JSON anidado que empieza con '{'
      final int jsonStartIndex = errorString.indexOf('{');
      if (jsonStartIndex != -1) {
        // Extrae la sub-cadena que parece JSON
        final String jsonPart = errorString.substring(jsonStartIndex);
        try {
          // Intenta decodificarla
          final nestedJson = jsonDecode(jsonPart) as Map<String, dynamic>;

          // Si tiene un campo 'detail', ¡lo usamos como título!
          if (nestedJson['detail'] != null) {
            title = nestedJson['detail'] as String;
          }
        } catch (e) {
          // Si falla el parseo, no hacemos nada.
          // 'title' se quedará con el valor de 'message'.
          debugPrint('⚠️ No se pudo parsear el JSON anidado en ApiError: $e');
        }
      }
    }
    // --- FIN DE LA NUEVA LÓGICA ---

    return ApiError(
      // 3. 'code' en tu JSON es un int, lo convertimos a String
      code: (json['code'] ?? 'N/A').toString(),

      // 4. Asignamos el título (que ahora puede ser el 'detail')
      title: title,

      // 5. Asignamos los errores de validación parseados
      validationErrors: errors,
    );
  }

  /// ✅ GETTER ACTUALIZADO: Formatea todos los errores de validación en un solo string.
  /// Esto es lo que probablemente muestras en el SnackBar o Dialog.
  String get message {
    // Si no hay errores de validación específicos, devuelve el título general
    if (validationErrors.isEmpty) {
      return title;
    }

    // Si hay errores, junta todos los mensajes de error en una sola lista
    List<String> allErrorMessages = [];
    validationErrors.values.forEach((errorList) {
      allErrorMessages.addAll(errorList);
    });

    // Devuelve todos los mensajes unidos por un salto de línea
    // (Ej: "The usuario has already been taken.\nThe altura field must be a number.")
    return allErrorMessages.join('\n');
  }
}

class ApiService {
  // ✅ Cargar desde .env en lugar de constante hardcodeada
  static String get baseUrl =>
      dotenv.env['API_BASE_URL'] ?? 'http://localhost/api/v1';
  static const int timeoutSeconds = 200; //45;
  static String _localTimezone = 'America/Lima';

  static final _internetStatusController = StreamController<bool>.broadcast();
  static Stream<bool> get internetStatusStream =>
      _internetStatusController.stream;
  static bool isOnline =
      true; // Asumimos true al inicio para no bloquear de golpe
  static bool _isChecking = false;

  static String get localTimezone => _localTimezone;

  static Future<void> initialize() async {
    try {
      _localTimezone = await FlutterTimezone.getLocalTimezone();
      debugPrint('🌍 Zona horaria detectada: $_localTimezone');
    } catch (e) {
      debugPrint('⚠️ Error obteniendo zona horaria, usando default: $e');
      _localTimezone = 'America/Lima';
    }

    Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      if (results.contains(ConnectivityResult.none)) {
        _internetStatusController.add(false);
        isOnline = false;
      } else {
        _checkRealInternet();
      }
    });

    // Verificación inicial
    _checkRealInternet();
  }

// ✅ NUEVO MÉTODO PRIVADO: Chequeo real de DNS
  static Future<void> _checkRealInternet() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      final bool hasInternet =
          result.isNotEmpty && result[0].rawAddress.isNotEmpty;

      if (isOnline != hasInternet) {
        isOnline = hasInternet;
        _internetStatusController.add(hasInternet);
      }
    } catch (e) {
      if (isOnline) {
        isOnline = false;
        _internetStatusController.add(false);
      }
    } finally {
      _isChecking = false;
    }
  }

  static Map<String, String> getHeaders(String? token) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ✅ MODIFICADO: request principal con soporte para el nuevo formato
  static Future<ApiResponse<T>> request<T>({
    required String endpoint,
    required String method,
    Map<String, dynamic>? body,
    String? token,
    Map<String, String>? extraHeaders,
    T Function(dynamic)? fromJson,
    Map<String, String>? queryParameters,
    bool includeTimezone = false,
  }) async {
    try {
      var uri = Uri.parse('$baseUrl/$endpoint');
      if (queryParameters != null && queryParameters.isNotEmpty) {
        uri = uri.replace(queryParameters: queryParameters);
      }

      final headers = {...getHeaders(token), ...?extraHeaders};

      if (includeTimezone && body != null) {
        body['timezone'] = _localTimezone;
      }

      debugPrint('📡 ${method.toUpperCase()} $uri');
      if (body != null) debugPrint('📦 Body: ${json.encode(body)}');

      http.Response response;

      switch (method.toUpperCase()) {
        case 'GET':
          response = await http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: timeoutSeconds));
          break;
        case 'POST':
          response = await http
              .post(
                uri,
                headers: headers,
                body: body != null ? json.encode(body) : null,
              )
              .timeout(const Duration(seconds: timeoutSeconds));
          break;
        case 'PUT':
          response = await http
              .put(
                uri,
                headers: headers,
                body: body != null ? json.encode(body) : null,
              )
              .timeout(const Duration(seconds: timeoutSeconds));
          break;
        case 'PATCH':
          response = await http
              .patch(
                uri,
                headers: headers,
                body: body != null ? json.encode(body) : null,
              )
              .timeout(const Duration(seconds: timeoutSeconds));
          break;
        case 'DELETE':
          response = await http
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: timeoutSeconds));
          break;
        default:
          final errorTitle = 'Método HTTP no soportado: $method';
          return ApiResponse.error(
            description: 'Método HTTP no soportado',
            error: ApiError(
              code: 'INVALID_METHOD',
              title: errorTitle,
              validationErrors: {},
            ),
            statusCode: 405,
          );
      }

      debugPrint('✅ $endpoint Status: ${response.statusCode}');

      // Manejar respuestas vacías
      if (response.body.isEmpty) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return ApiResponse.success(
            description: 'Operación exitosa',
            data: null,
            statusCode: response.statusCode,
          );
        } else {
          final errorTitle = 'El servidor devolvió una respuesta vacía';
          return ApiResponse.error(
            description: 'Error desconocido', // O puedes usar errorTitle
            error: ApiError(
              code: 'EMPTY_RESPONSE',
              title: errorTitle,
              validationErrors: {},
            ),
            statusCode: response.statusCode,
          );
        }
      }

      // ✅ Decodificar respuesta
      final responseBody = json.decode(response.body) as Map<String, dynamic>;
      print("$endpoint se viene");
      // ✅ Parsear con el nuevo formato
      return ApiResponse<T>.fromJson(
        responseBody,
        fromJson,
        response.statusCode,
        endpoint: endpoint,
      );
    } on TimeoutException {
      debugPrint('⏱️ Timeout');
      final errorTitle = 'Tiempo de espera agotado. Verifica tu conexión.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'TIMEOUT',
          title: errorTitle,
          validationErrors: {}, // No es un error de validación
        ),
        statusCode: 408,
      );
    } on http.ClientException catch (e) {
      debugPrint('🔌 Client error: ${e.message}');
      final errorTitle = 'Error de conexión. Revisa tu conexión a internet.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'CONNECTION_ERROR',
          title: errorTitle,
          validationErrors: {}, // No es un error de validación
        ),
        statusCode: 503,
      );
    } on FormatException catch (e) {
      debugPrint('📄 Format error: ${e.message}');
      final errorTitle = 'Error en el formato de la respuesta del servidor.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'FORMAT_ERROR',
          title: errorTitle,
          validationErrors: {}, // No es un error de validación
        ),
        statusCode: 400,
      );
    } catch (e, stacktrace) {
      debugPrint('❌ Unexpected error: $e\n$stacktrace');
      // Usamos e.toString() para dar un poco más de contexto
      final errorTitle = 'Error inesperado: ${e.toString()}';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'UNEXPECTED_ERROR',
          title: errorTitle,
          validationErrors: {}, // No es un error de validación
        ),
        statusCode: 500,
      );
    }
  }

  // ✅ authenticatedRequest - sin cambios, ya funciona bien
  static Future<ApiResponse<T>> authenticatedRequest<T>({
    required AuthService authService,
    required String endpoint,
    required String method,
    dynamic body,
    T Function(dynamic)? fromJson,
    Map<String, String>? queryParameters,
    bool includeTimezone = false,
  }) async {
    String? token = authService.accessToken;

    if (token == null) {
      if (token == null) {
        final errorTitle = 'No hay un token de acceso disponible.';
        return ApiResponse.error(
          description: 'No autorizado', // O puedes usar errorTitle aquí también
          error: ApiError(
            code: 'NO_TOKEN',
            title: errorTitle,
            validationErrors: {},
          ),
          statusCode: 401,
        );
      }
    }

    if (includeTimezone && body != null) {
      body['timezone'] = _localTimezone;
    }

    var response = await request<T>(
      endpoint: endpoint,
      method: method,
      body: body,
      token: token,
      fromJson: fromJson,
      queryParameters: queryParameters,
    );

    if (response.statusCode == 401) {
      debugPrint('🔄 Token expirado. Intentando refrescar...');

      final refreshed = await authService.refreshUserToken();

      if (refreshed) {
        debugPrint('✅ Token refrescado. Reintentando petición...');

        response = await request<T>(
          endpoint: endpoint,
          method: method,
          body: body,
          token: authService.accessToken,
          fromJson: fromJson,
          queryParameters: queryParameters,
        );
      } else {
        debugPrint('❌ No se pudo refrescar el token.');
      }
    }

    return response;
  }

  static Future<ApiResponse<T>> multipartRequest<T>({
    required String endpoint,
    required String method,
    Map<String, dynamic>? fields,
    Map<String, File>? files,
    String? token,
    Map<String, String>? extraHeaders,
    bool sendFieldsAsJson = false,
    String jsonFieldName = "metadata",
    T Function(dynamic)? fromJson,
    bool includeTimezone = false,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/$endpoint');
      final request = http.MultipartRequest(method.toUpperCase(), url);

      debugPrint('📡 ${method.toUpperCase()} MULTIPART $url');

      // ✅ Headers (incluyendo autorización)
      final headers = getHeaders(token);
      if (extraHeaders != null) {
        headers.addAll(extraHeaders);
      }
      // ⚠️ IMPORTANTE: Remover Content-Type para multipart (se añade automáticamente)
      headers.remove('Content-Type');
      request.headers.addAll(headers);

      // ✅ Agregar timezone si se solicita
      if (includeTimezone && fields != null) {
        fields['timezone'] = _localTimezone;
      }

      // ✅ Campos
      if (fields != null) {
        if (sendFieldsAsJson) {
          // Enviar todos los campos como un solo JSON
          request.fields[jsonFieldName] = json.encode(fields);
          debugPrint('📦 JSON Field "$jsonFieldName": ${json.encode(fields)}');
        } else {
          // Enviar cada campo individualmente
          fields.forEach((key, value) {
            if (value is Map || value is List) {
              request.fields[key] = json.encode(value);
            } else if (value != null) {
              request.fields[key] = value.toString();
            }
          });
          debugPrint('📦 Fields: ${request.fields}');
        }
      }

      // ✅ Archivos
      if (files != null && files.isNotEmpty) {
        for (final entry in files.entries) {
          final file = entry.value;
          final fieldName = entry.key;

          // Verificar que el archivo existe
          if (!await file.exists()) {
            throw Exception('El archivo ${file.path} no existe');
          }

          final stream = http.ByteStream(file.openRead());
          final length = await file.length();
          final filename = p.basename(file.path);

          final multipartFile = http.MultipartFile(
            fieldName,
            stream,
            length,
            filename: filename,
          );
          request.files.add(multipartFile);

          debugPrint(
              '📎 Archivo agregado: $fieldName = $filename (${length} bytes)');
        }
      }

      // ✅ Enviar request
      final streamedResponse =
          await request.send().timeout(const Duration(seconds: timeoutSeconds));

      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('✅ Status: ${response.statusCode}');

      // ✅ Manejar respuestas vacías
      if (response.body.isEmpty) {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return ApiResponse.success(
            description: 'Operación exitosa',
            data: null,
            statusCode: response.statusCode,
          );
        } else {
          final errorTitle = 'El servidor devolvió una respuesta vacía';
          return ApiResponse.error(
            description: 'Error desconocido',
            error: ApiError(
              code: 'EMPTY_RESPONSE',
              title: errorTitle,
              validationErrors: {},
            ),
            statusCode: response.statusCode,
          );
        }
      }

      // ✅ Decodificar respuesta
      final responseBody = json.decode(response.body) as Map<String, dynamic>;
      debugPrint('📥 Response: $responseBody');

      // ✅ Parsear con el formato estándar
      return ApiResponse<T>.fromJson(
        responseBody,
        fromJson,
        response.statusCode,
      );
    } on TimeoutException {
      debugPrint('⏱️ Timeout');
      final errorTitle = 'Tiempo de espera agotado. Verifica tu conexión.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'TIMEOUT',
          title: errorTitle,
          validationErrors: {},
        ),
        statusCode: 408,
      );
    } on http.ClientException catch (e) {
      debugPrint('🔌 Client error: ${e.message}');
      final errorTitle = 'Error de conexión. Revisa tu conexión a internet.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'CONNECTION_ERROR',
          title: errorTitle,
          validationErrors: {},
        ),
        statusCode: 503,
      );
    } on FormatException catch (e) {
      debugPrint('📄 Format error: ${e.message}');
      final errorTitle = 'Error en el formato de la respuesta del servidor.';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'FORMAT_ERROR',
          title: errorTitle,
          validationErrors: {},
        ),
        statusCode: 400,
      );
    } catch (e, stacktrace) {
      debugPrint('❌ Unexpected error: $e\n$stacktrace');
      final errorTitle = 'Error inesperado: ${e.toString()}';
      return ApiResponse.error(
        description: errorTitle,
        error: ApiError(
          code: 'UNEXPECTED_ERROR',
          title: errorTitle,
          validationErrors: {},
        ),
        statusCode: 500,
      );
    }
  }

  static Future<ApiResponse<T>> authenticatedMultipartRequest<T>({
    required AuthService authService,
    required String endpoint,
    required String method,
    Map<String, dynamic>? fields,
    Map<String, File>? files,
    bool sendFieldsAsJson = false,
    String jsonFieldName = "metadata",
    T Function(dynamic)? fromJson,
    bool includeTimezone = false,
  }) async {
    String? token = authService.accessToken;

    if (token == null) {
      final errorTitle = 'No hay un token de acceso disponible.';
      return ApiResponse.error(
        description: 'No autorizado',
        error: ApiError(
          code: 'NO_TOKEN',
          title: errorTitle,
          validationErrors: {},
        ),
        statusCode: 401,
      );
    }

    return await multipartRequest<T>(
      endpoint: endpoint,
      method: method,
      fields: fields,
      files: files,
      token: token,
      sendFieldsAsJson: sendFieldsAsJson,
      jsonFieldName: jsonFieldName,
      fromJson: fromJson,
      includeTimezone: includeTimezone,
    );
  }
}
