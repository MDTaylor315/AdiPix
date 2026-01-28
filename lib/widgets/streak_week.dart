import 'package:adipix/theme/app_theme.dart';
import 'package:flutter/material.dart';

// --- ✅ 1. MODELO DE DATOS (Sin cambios) ---
class DayStatus {
  final String day; // "Lun"
  final int dayNumber; // 1
  final bool completed; // true si ya pasó

  DayStatus({
    required this.day,
    required this.dayNumber,
    required this.completed,
  });
}

// --- ✅ 2. WIDGET PRINCIPAL (Sin cambios en la lógica, solo quité el contador como hiciste) ---
class WeeklyStreakWidget extends StatelessWidget {
  final List<DayStatus> days;
  final String? title;
  final TextStyle? titleStyle;
  final TextStyle? counterStyle;
  final int selectedDay;
  final ValueChanged<int> onDaySelected;

  const WeeklyStreakWidget({
    super.key,
    required this.days,
    required this.selectedDay,
    required this.onDaySelected,
    this.title = 'Esta semana',
    this.titleStyle,
    this.counterStyle,
  }) : assert(days.length == 7, 'Must provide exactly 7 days');

  @override
  Widget build(BuildContext context) {
    // final completedDays = days.where((d) => d.completed).length; // Comentado como en tu código

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title!,
              style: titleStyle ??
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            // ✅ Contador de días comentado
            /* Text(
              '$completedDays Días',
              style: counterStyle ??
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),*/
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: days.map((day) {
            final isSelected = day.dayNumber == selectedDay;

            return _DayPill(
              day: day.day,
              isCompleted: day.completed,
              isSelected: isSelected,
              onTap: () => onDaySelected(day.dayNumber),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// --- ✅ 3. PÍLDORA DEL DÍA (LÓGICA CORREGIDA) ---
class _DayPill extends StatelessWidget {
  final String day;
  final bool isCompleted;
  final bool isSelected;
  final VoidCallback onTap;

  const _DayPill({
    required this.day,
    required this.isCompleted,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // --- Lógica de estilo para 3 estados ---
    final Color pillColor;
    final Color textColor;
    final Color checkContainerColor;
    final Color checkIconColor;
    final BoxBorder? border;

    if (isSelected) {
      // --- ESTADO: SELECCIONADO ---
      // Prioridad alta: El fondo es azul, el texto es blanco.
      pillColor = AppTheme.primaryColor;
      textColor = Colors.white;

      // ✅ FIX: El check debe ser legible (blanco sobre azul)
      checkContainerColor =
          AppTheme.primaryColor; // Fondo del check = fondo de la píldora
      checkIconColor = Colors.white; // Icono del check es blanco

      // ✅ Añadimos un borde blanco para mayor claridad
      border = Border.all(color: Colors.white.withOpacity(0.8), width: 2);
    } else if (isCompleted) {
      // --- ESTADO: COMPLETADO (pero no seleccionado) ---
      // El fondo es azul, el texto es blanco.
      pillColor = AppTheme.primaryColor.withOpacity(0.9);
      textColor = Colors.white;

      // El check es un círculo blanco con un icono azul
      checkContainerColor = Colors.white;
      checkIconColor = AppTheme.primaryColor;
      border = null;
    } else {
      // --- ESTADO: NORMAL (ni completado, ni seleccionado) ---
      // El fondo es gris claro, el texto es azul.
      pillColor = AppTheme.unselected;
      textColor = AppTheme.primaryColor;

      // El check es un círculo gris con un icono "invisible" (mismo color)
      checkContainerColor = AppTheme.greyBorder;
      checkIconColor = AppTheme.unselected; // Oculta el check
      border = null;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 60,
        decoration: BoxDecoration(
          color: pillColor,
          borderRadius: BorderRadius.circular(100),
          border: border, // ✅ Aplica el borde
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Text(
              day,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: checkContainerColor, // ✅ Color de fondo del check
                borderRadius: BorderRadius.circular(100),
              ),
              child: Icon(
                Icons.check,
                size: 16,
                color: checkIconColor, // ✅ Color del icono del check
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- ✅ 4. HELPER (Sin cambios) ---
class WeeklyStreakHelper {
  static List<DayStatus> createWeek({
    bool mondayCompleted = false,
    bool tuesdayCompleted = false,
    bool wednesdayCompleted = false,
    bool thursdayCompleted = false,
    bool fridayCompleted = false,
    bool saturdayCompleted = false,
    bool sundayCompleted = false,
  }) {
    return [
      DayStatus(day: 'Lun', dayNumber: 1, completed: mondayCompleted),
      DayStatus(day: 'Mar', dayNumber: 2, completed: tuesdayCompleted),
      DayStatus(day: 'Mie', dayNumber: 3, completed: wednesdayCompleted),
      DayStatus(day: 'Jue', dayNumber: 4, completed: thursdayCompleted),
      DayStatus(day: 'Vie', dayNumber: 5, completed: fridayCompleted),
      DayStatus(day: 'Sáb', dayNumber: 6, completed: saturdayCompleted),
      DayStatus(day: 'Dom', dayNumber: 7, completed: sundayCompleted),
    ];
  }
}
