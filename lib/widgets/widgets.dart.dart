import 'package:adipix/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Asegúrate de tener esta importación al principio de tu archivo:
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
// ... (y la importación de tu AuthService)
import 'package:adipix/providers/auth_provider.dart';

Widget buildHeader(BuildContext context) {
  // --- AÑADIDO ---

  // 1. Obtenemos la fecha actual y la formateamos
  final now = DateTime.now();
  final formattedDate = DateFormat("d 'de' MMMM, yyyy", 'es').format(now);

  // 2. Obtenemos el AuthService del contexto
  // Usamos .read para que no se reconstruya si el authService cambia
  final authService = context.read<AuthService>();

  // 3. Obtenemos el nombre del usuario (ajusta 'nombre' si la propiedad se llama 'name' o similar)
  // Usamos '??' para poner 'Usuario' si el nombre es nulo
  final userName = authService.user?.alias ?? 'Usuario';

  // --- FIN DE LO AÑADIDO ---

  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Fecha actual
      Row(
        children: [
          Icon(Icons.calendar_month),
          SizedBox(
            width: 8,
          ),
          Text(
            formattedDate, // Fecha dinámica
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),

      // --- CAMBIO AQUÍ ---
      // Saludo
      Text(
        'Hola $userName 👋', // Nombre de usuario dinámico
        style: AppTheme.lightTheme.textTheme.headlineLarge,
      ),
      // --- FIN DEL CAMBIO ---

      const SizedBox(height: 4),
      // Mensaje de ánimo
      const Text(
        '¡Hoy guardaremos tu progreso!',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ],
  );
}
