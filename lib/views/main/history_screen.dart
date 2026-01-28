// lib/views/main/history_screen.dart

import 'package:adipix/repositories/picture_repository.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/Examen.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<ApiResponse<List<Examen>>> _historialFuture;

  @override
  void initState() {
    super.initState();
    _loadHistorial();
  }

  void _loadHistorial() {
    final authService = context.read<AuthService>();
    _historialFuture =
        PictureRepository.getPicturesHistorial(authService: authService);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _loadHistorial();
          });
        },
        child: FutureBuilder<ApiResponse<List<Examen>>>(
          future: _historialFuture,
          builder: (context, snapshot) {
            // ✅ Loading
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            // ✅ Error
            if (snapshot.hasError || snapshot.data?.hasError == true) {
              return _buildErrorView(
                snapshot.data?.error?.message ?? 'Error al cargar historial',
              );
            }

            // ✅ Sin datos
            final examenes = snapshot.data?.data ?? [];

            // ✅ Filtrar solo los que tienen imágenes
            final examenesConImagenes =
                examenes.where((e) => e.hasImages).toList();

            if (examenesConImagenes.isEmpty) {
              return _buildEmptyView();
            }

            // --- INICIO DE LA MODIFICACIÓN ---

            // 1. Creamos una copia de la lista para ordenarla (sin modificar la original)
            final sortedExamenes = List<Examen>.from(examenesConImagenes);

            // 2. Ordenamos la lista para encontrar la fecha más reciente (descendente)
            try {
              sortedExamenes
                  .sort((a, b) => b.fechaRealizada.compareTo(a.fechaRealizada));
            } catch (e) {
              // Manejo de error por si la propiedad 'fecha' no existe
              debugPrint("Error al ordenar exámenes: $e");
              debugPrint(
                  "Asegúrate de que 'Examen' tenga una propiedad 'fecha' de tipo DateTime.");
            }

            // 3. Obtenemos la fecha más reciente y calculamos la sugerida
            String formattedSuggestedDate = 'No disponible';
            if (sortedExamenes.isNotEmpty) {
              final DateTime latestDate = sortedExamenes.first.fechaRealizada;
              final DateTime suggestedDate =
                  latestDate.add(const Duration(days: 7));

              // 4. Formateamos la fecha
              formattedSuggestedDate =
                  DateFormat("dd 'de' MMMM 'de' yyyy", 'es')
                      .format(suggestedDate);
            }

            // ✅ Mostrar lista
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                const Text(
                  "Historial corporal",
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 24),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Revisa tus fotos y mediciones anteriores.",
                  style: TextStyle(fontSize: 16),
                ),
                Text(
                  "Próxima toma sugerida: $formattedSuggestedDate",
                  style: TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 24),

                // ✅ Lista de exámenes
                ...examenesConImagenes.map((examen) {
                  return _HistoryEntry(examen: examen);
                }).toList(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.camera_alt_outlined,
                        size: 80, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    const Text(
                      'Aún no tienes historial',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tus fotos de seguimiento aparecerán aquí',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorView(String message) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    const Text(
                      'Error al cargar historial',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _loadHistorial();
                        });
                      },
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Widget para mostrar una sola entrada del historial
class _HistoryEntry extends StatelessWidget {
  final Examen examen;

  const _HistoryEntry({required this.examen});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ✅ Fecha
          Text(
            examen.fechaFormateada,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),

          // ✅ Stats (peso y edad)
          Text(
            '${examen.peso} ${examen.sistemaPeso} • ${examen.altura} ${examen.sistemaAltura} • ${examen.edad} años',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),

          // ✅ Fila de Fotos
          Row(
            children: [
              // Foto Frontal
              Expanded(
                child: _buildPhotoCard(
                  examen.imgFrontal!,
                  'Frontal',
                ),
              ),
              const SizedBox(width: 16),
              // Foto Lateral
              Expanded(
                child: _buildPhotoCard(
                  examen.imgLateral!,
                  'Lateral',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoCard(String imageUrl, String label) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            color: Colors.grey[200],
            child: AspectRatio(
              aspectRatio: 3 / 4,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      value: loadingProgress.expectedTotalBytes != null
                          ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                          : null,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(Icons.error_outline, color: Colors.red),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.grey,
          ),
        ),
      ],
    );
  }
}
