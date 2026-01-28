import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/widgets/widgets.dart.dart';
import 'package:flutter/material.dart';

class ReminderScreen extends StatelessWidget {
  const ReminderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment
                .stretch, // 🔹 Hace que todo use el ancho completo
            children: [
              // Encabezado o fecha
              buildHeader(context),
              const SizedBox(height: 32),

              // Imagen principal (ancho completo)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 280,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/img/couple.png',
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 100,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.white.withOpacity(0.0),
                                Colors.white.withOpacity(1.0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Título de progreso
              const Text(
                "¡Llevas un gran progreso!",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.left, // 🔹 Alineado a la izquierda
              ),
              const SizedBox(height: 16),

              // Recordatorio
              const Text(
                "Recuerda tomarte tu foto mensual antes de ir a la pestaña de inicio.",
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                ),
                textAlign: TextAlign.left, // 🔹 Alineado a la izquierda
              ),
              const SizedBox(height: 24),

              // Recomendaciones
              const Text(
                "Recomendaciones:",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.left,
              ),
              const SizedBox(height: 12),

              _buildRecommendationItem(
                  "Usar ropa interior o pegada al cuerpo."),
              _buildRecommendationItem("Tener buena iluminación."),
              _buildRecommendationItem("Tener fondo de un solo color."),
              _buildRecommendationItem(
                  "Cabello corto / moño alto (cabello largo)"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecommendationItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("• ", style: TextStyle(fontSize: 16)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 16,
                height: 1.5,
              ),
              textAlign: TextAlign.left, // 🔹 Alineado a la izquierda también
            ),
          ),
        ],
      ),
    );
  }
}
