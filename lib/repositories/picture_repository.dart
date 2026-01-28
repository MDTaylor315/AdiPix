import 'dart:io';

import 'package:adipix/models/Examen.dart';
import 'package:adipix/models/Usuario.dart';
import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:ntp/ntp.dart';

class PictureRepository {
  // Login o registro de estudiante
  static Future<ApiResponse<Map<String, dynamic>>> evaluate(
      {required int idUsuario,
      required int edad,
      required double peso,
      required String sexo,
      required double altura,
      required File imgFrontal,
      required File imgLateral}) async {
    // Construimos el body final aquí, en el repositorio
    final Map<String, dynamic> body = {
      "idUsuario": idUsuario,
      "edad": edad,
      "peso": peso,
      "sexo": sexo,
      "altura": altura,
    };

    return ApiService.multipartRequest(
        endpoint: "evaluacion/registrar",
        method: 'POST',
        fields: body,
        files: {
          'frontal_image': imgFrontal,
          'lateral_image': imgLateral,
        },
        fromJson: (json) => json as Map<String, dynamic>);
  }

  static Future<ApiResponse<List<Examen>>> getPicturesHistorial({
    required AuthService authService,
    DateTime? fechaInicial,
    DateTime? fechaFin,
  }) async {
    // Construimos el body final aquí, en el repositorio
    DateTime inicio = fechaInicial ??
        (await NTP.now()).toLocal().subtract(const Duration(days: 30));
    DateTime fin = fechaFin ?? await NTP.now();
    String inicioParse = DateFormat('yyyy-MM-dd').format(inicio);
    String finParse = DateFormat('yyyy-MM-dd').format(fin);

    final response = await ApiService.authenticatedRequest<dynamic>(
      // 🔥 Usar dynamic
      authService: authService,
      endpoint:
          "historial-corporal/${authService.user!.id}/$inicioParse/$finParse",
      method: 'GET',
      fromJson: (json) => json, // 🔥 Retornar el json tal cual
    );

    if (response.isSuccess && response.data != null) {
      // ✅ Verificar si data es Map o List
      final dynamic rawData = response.data;
      List<dynamic> dataList;

      if (rawData is Map<String, dynamic>) {
        // Si viene envuelto en {success: true, data: [...]}
        dataList = rawData['data'] as List<dynamic>;
      } else if (rawData is List<dynamic>) {
        // Si viene directo como array
        dataList = rawData;
      } else {
        return ApiResponse.error(
          description: 'Formato de respuesta inesperado',
          statusCode: response.statusCode,
          error: ApiError(
              code: '1',
              title: 'Formato de respuesta inesperado',
              validationErrors: {}),
        );
      }

      final examenes = dataList
          .map((json) => Examen.fromJson(json as Map<String, dynamic>))
          .toList();

      return ApiResponse.success(
        description: response.description,
        data: examenes,
        statusCode: response.statusCode,
      );
    }

    // Si falla o no hay data, retornamos el error
    return ApiResponse.error(
      description: response.description,
      statusCode: response.statusCode,
      error: response.error!,
    );
  }
}
