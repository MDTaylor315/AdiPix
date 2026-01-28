import 'dart:io';
import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/providers/body_tracking_provider.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';

// Asegúrate que la ruta sea correcta

// --- COLORES (Puedes moverlos a tu AppTheme) ---
const Color primaryColor = Color(0xFF003366);
const Color secondaryTextColor = Color(0xFF5A7184);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color iconButtonBg = Color(0xFFB8C2CC);
const Color iconButtonIcon = Color(0xFFF8F9FA);
const Color centerButtonBg = Color(0xFFF2F4F6);
const Color centerButtonIcon = Color(0xFF425466);
const Color placeholderBg = Color(0xFFDDE3E9);
const Color errorColor = Colors.red;

// --- WIDGET PRINCIPAL (Wrapper del Provider) ---
class BodyTrackingScreen extends StatelessWidget {
  const BodyTrackingScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();

    return ChangeNotifierProvider(
      create: (_) => BodyTrackingProvider(authService: authService)
        ..loadCameras(), // Carga las cámaras al crear el provider
      child: const _BodyTrackingView(),
    );
  }
}

// --- UI (La vista que reacciona a los cambios) ---
class _BodyTrackingView extends StatelessWidget {
  const _BodyTrackingView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BodyTrackingProvider>();
    Widget currentStepWidget;

    if (provider.cameras.isEmpty) {
      return const Scaffold(
        backgroundColor: backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    switch (provider.currentStep) {
      case BodyTrackingStep.initial:
        currentStepWidget = _InitialStepView();
        break;
      case BodyTrackingStep.takeFrontal:
        currentStepWidget = _CaptureStepView(
          // ✅ SIN KEY - Permite reusar el mismo widget
          isFrontal: true,
          camera: provider.currentCamera!,
        );
        break;
      case BodyTrackingStep.takeLateral:
        currentStepWidget = _CaptureStepView(
          // ✅ SIN KEY - Reutiliza el widget existente
          isFrontal: false,
          camera: provider.currentCamera!,
        );
        break;
      case BodyTrackingStep.summary:
        currentStepWidget = _SummaryStepView();
        break;
    }

    return WillPopScope(
      onWillPop: () async {
        // ✅ Si es primera sesión y está en initial, NO permitir salir
        if (provider.isFirstSession &&
            provider.currentStep == BodyTrackingStep.initial) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content:
                  Text('Debes completar el registro de fotos para continuar'),
              backgroundColor: errorColor,
            ),
          );
          return false;
        }

        if (provider.shouldShowBackButton) {
          _handleBackButton(context, provider);
          return false;
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: backgroundColor,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          leading: provider.shouldShowBackButton
              ? IconButton(
                  icon: const Icon(Icons.arrow_back, color: primaryColor),
                  onPressed: () => _handleBackButton(context, provider),
                )
              : const SizedBox.shrink(),
          automaticallyImplyLeading: provider.shouldShowBackButton,
        ),
        body: currentStepWidget,
      ),
    );
  }

  void _handleBackButton(BuildContext context, BodyTrackingProvider provider) {
    switch (provider.currentStep) {
      case BodyTrackingStep.initial:
        // ✅ Solo permitir salir si NO es primera sesión
        if (!provider.isFirstSession) {
          Navigator.of(context).pop();
        }
        break;

      case BodyTrackingStep.takeFrontal:
      case BodyTrackingStep.takeLateral:
        if (provider.isRetakeFlow) {
          provider.goToSummary();
        } else {
          provider.previousStep();
        }
        break;

      case BodyTrackingStep.summary:
        // ✅ Solo permitir salir si NO es primera sesión
        if (!provider.isFirstSession) {
          Navigator.of(context).pop();
        }
        break;
    }
  }
}

// --- WIDGETS DE PASOS ---

/// PASO 1: VISTA INICIAL (Stateless)
/// PASO 1: VISTA INICIAL (Convertida a StatefulWidget para manejar los checks)
class _InitialStepView extends StatefulWidget {
  @override
  State<_InitialStepView> createState() => _InitialStepViewState();
}

class _InitialStepViewState extends State<_InitialStepView> {
  // Lista de estados para los 4 checkboxes
  final List<bool> _checkboxStates = [false, false, false, false];

  // Propiedad calculada para saber si todos están marcados
  bool get _allChecked => _checkboxStates.every((status) => status == true);

  @override
  Widget build(BuildContext context) {
    final provider = context.read<BodyTrackingProvider>();

    return Column(
      children: [
        // 1. ÁREA DE SCROLL (Contenido superior)
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Seguimiento corporal',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: primaryColor)),
                const SizedBox(height: 8),
                const Text(
                    'Cada mes te tomarás una foto para registrar tu progreso',
                    style: TextStyle(fontSize: 16, color: secondaryTextColor)),
                const SizedBox(height: 24),
                const Text('Recuerda seguir todas las indicaciones:',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: primaryColor)),
                const SizedBox(height: 12),

                // INDICACIÓN 1: Ropa interior
                _buildCheckboxItem(
                  index: 0,
                  content: Text.rich(
                    TextSpan(
                      text: 'Usar ',
                      children: [
                        TextSpan(
                          text: 'ropa interior o pegada al cuerpo',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),

                // INDICACIÓN 2: Iluminación
                _buildCheckboxItem(
                  index: 1,
                  content: Text.rich(
                    TextSpan(
                      text: 'Tener ',
                      children: [
                        TextSpan(
                          text: 'buena iluminación',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),

                // INDICACIÓN 3: Fondo
                _buildCheckboxItem(
                  index: 2,
                  content: Text.rich(
                    TextSpan(
                      text: 'Tener fondo de ',
                      children: [
                        TextSpan(
                          text: 'un solo color',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),

                // INDICACIÓN 4: Cabello
                _buildCheckboxItem(
                  index: 3,
                  content: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Cabello corto / moño alto',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, color: primaryColor),
                        ),
                        const TextSpan(text: ' (cabello largo).'),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),

        // 2. ÁREA FIJA INFERIOR (Instrucción + Botón)
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: backgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 5,
                offset: const Offset(0, -1),
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Una vez marques todas las indicaciones, presiona el botón 'Siguiente' para continuar",
                textAlign: TextAlign.start,
                style: TextStyle(fontSize: 14, color: secondaryTextColor),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _allChecked ? () => provider.nextStep() : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey[300],
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Siguiente',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 16), // Espacio extra para el área segura
            ],
          ),
        )
      ],
    );
  }

  // Widget helper para los ítems de checkbox
  Widget _buildCheckboxItem({
    required int index,
    required Widget content,
  }) {
    bool value = _checkboxStates[index];

    return InkWell(
      onTap: () => setState(() => _checkboxStates[index] = !value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // USANDO EL NUEVO CHECKBOX PERSONALIZABLE
            CustomStyledCheckbox(
              value: value,
              onChanged: (val) => setState(() => _checkboxStates[index] = val),
              activeColor: primaryColor, // Color cuando está activo
              icon: Icons.check, // ¡Cualquier icono que quieras!
              size: 24, // Tamaño del cuadro
              iconSize: 16, // Tamaño del check interno
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DefaultTextStyle(
                style: const TextStyle(
                    fontSize: 15, color: secondaryTextColor, height: 1.2),
                child: content,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// PASO 2 y 3: VISTA DE CAPTURA (Stateful)
class _CaptureStepView extends StatefulWidget {
  final bool isFrontal;
  final CameraDescription camera;

  const _CaptureStepView({
    Key? key,
    required this.isFrontal,
    required this.camera,
  }) : super(key: key);

  @override
  State<_CaptureStepView> createState() => _CaptureStepViewState();
}

class _CaptureStepViewState extends State<_CaptureStepView> {
  CameraController? _controller;
  bool _isCameraReady = false;
  final ImagePicker _picker = ImagePicker();
  FlashMode _flashMode = FlashMode.off;
  bool _isDisposing = false;
  bool _isInitializing = false; // ✅ Prevenir inicializaciones múltiples

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void didUpdateWidget(_CaptureStepView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // ✅ IMPORTANTE: No reinicializar, la cámara trasera es la misma
    // Solo actualizamos el UI si cambió el tipo de foto (frontal/lateral)
    debugPrint(
        "🔄 didUpdateWidget: ${oldWidget.isFrontal} → ${widget.isFrontal}");
  }

  Future<void> _initializeCamera() async {
    if (_isDisposing || _isInitializing) return;

    _isInitializing = true;
    debugPrint("🎬 Inicializando cámara...");

    if (mounted) {
      setState(() {
        _isCameraReady = false;
      });
    }

    try {
      // ✅ Esperar un poco antes de inicializar
      await Future.delayed(const Duration(milliseconds: 100));

      _controller = CameraController(
        widget.camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _controller!.initialize();

      if (_isDisposing || !mounted) {
        await _controller?.dispose();
        _isInitializing = false;
        return;
      }

      await _controller!.setFlashMode(FlashMode.off);

      if (mounted) {
        setState(() {
          _isCameraReady = true;
          _flashMode = FlashMode.off;
        });
      }

      debugPrint("✅ Cámara inicializada: ${widget.camera.name}");
    } catch (e) {
      debugPrint("❌ Error al inicializar la cámara: $e");
      if (mounted && !_isDisposing) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al inicializar la cámara'),
            backgroundColor: errorColor,
          ),
        );
      }
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _disposeController() async {
    if (_controller == null) return;

    try {
      if (_flashMode != FlashMode.off) {
        await _controller?.setFlashMode(FlashMode.off).timeout(
          const Duration(milliseconds: 500),
          onTimeout: () {
            debugPrint("⏱️ Timeout al apagar flash");
          },
        );
      }

      await _controller?.dispose();
      _controller = null;
      debugPrint("🗑️ Controlador de cámara liberado");
    } catch (e) {
      debugPrint("⚠️ Error al liberar cámara: $e");
    }
  }

  @override
  void dispose() {
    debugPrint("🔥 Disposing _CaptureStepView");
    _isDisposing = true;
    _disposeController();
    super.dispose();
  }

  Future<void> _onTakePicture() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isDisposing ||
        _isInitializing) {
      debugPrint("⚠️ Cámara no lista");
      return;
    }

    try {
      final XFile imageFile = await _controller!.takePicture();
      debugPrint("📸 Foto tomada: ${imageFile.path}");

      // ✅ Apagar el flash
      if (_flashMode != FlashMode.off && !_isDisposing) {
        try {
          await _controller!.setFlashMode(FlashMode.off).timeout(
                const Duration(milliseconds: 300),
              );
          if (mounted && !_isDisposing) {
            setState(() {
              _flashMode = FlashMode.off;
            });
          }
          debugPrint("💡 Flash desactivado");
        } catch (e) {
          debugPrint("⚠️ Error al apagar flash: $e");
        }
      }

      // ✅ Guardar y avanzar
      if (mounted && !_isDisposing) {
        context
            .read<BodyTrackingProvider>()
            .savePictureAndAdvance(widget.isFrontal, imageFile.path);
      }
    } catch (e) {
      debugPrint("❌ Error al tomar la foto: $e");
      if (mounted && !_isDisposing) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al tomar la foto'),
            backgroundColor: errorColor,
          ),
        );
      }
    }
  }

  Future<void> _onPickFromGallery() async {
    if (_isDisposing) return;

    try {
      final XFile? imageFile =
          await _picker.pickImage(source: ImageSource.gallery);
      if (imageFile != null && mounted && !_isDisposing) {
        if (_flashMode != FlashMode.off && _controller != null) {
          try {
            await _controller!.setFlashMode(FlashMode.off).timeout(
                  const Duration(milliseconds: 300),
                );
            if (mounted) {
              setState(() {
                _flashMode = FlashMode.off;
              });
            }
          } catch (e) {
            debugPrint("⚠️ Error al apagar flash: $e");
          }
        }

        context
            .read<BodyTrackingProvider>()
            .savePictureAndAdvance(widget.isFrontal, imageFile.path);
      }
    } catch (e) {}
  }

  Future<void> _toggleFlash() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isDisposing ||
        _isInitializing) {
      debugPrint("⚠️ Cámara no lista para cambiar flash");
      return;
    }

    if (widget.camera.lensDirection == CameraLensDirection.front) {
      debugPrint("⚠️ Cámara frontal no tiene flash");
      if (mounted && !_isDisposing) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('La cámara frontal no tiene flash'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    FlashMode nextMode =
        _flashMode == FlashMode.off ? FlashMode.torch : FlashMode.off;

    try {
      await _controller!.setFlashMode(nextMode).timeout(
            const Duration(seconds: 1),
          );
      if (mounted && !_isDisposing) {
        setState(() {
          _flashMode = nextMode;
        });
      }
      debugPrint(
          "💡 Flash ${nextMode == FlashMode.off ? 'apagado' : 'encendido'}");
    } catch (e) {
      debugPrint("❌ Error al cambiar el modo de flash: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFlash =
        widget.camera.lensDirection == CameraLensDirection.back;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Seguimiento corporal',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: primaryColor)),
          const SizedBox(height: 0),
          const Text('Cada mes te tomarás una foto para registrar tu progreso',
              style: TextStyle(fontSize: 16, color: secondaryTextColor)),
          const SizedBox(height: 32),
          Center(
            child: Text(
                widget.isFrontal ? 'Párate de frente' : 'Párate de lado',
                style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: primaryColor)),
          ),
          SizedBox(
            height: 10,
          ),
          if (_isCameraReady &&
              _controller != null &&
              !_isDisposing &&
              !_isInitializing)
            Center(
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.55,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: CameraPreview(_controller!),
                ),
              ),
            )
          else
            _buildImagePlaceholder(isLoading: true),
          /*const SizedBox(height: 32),
          RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 15,
                color: secondaryTextColor,
              ),
              children: [
                TextSpan(
                  text:
                      widget.isFrontal ? 'Párate de frente' : 'Párate de lado',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const TextSpan(
                  text: ', de preferencia sin ropa para mejor precisión.',
                ),
              ],
            ),
          ),*/
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildIconButton(
                icon: _flashMode == FlashMode.off
                    ? Icons.flash_off
                    : Icons.flash_on,
                onPressed: hasFlash ? _toggleFlash : null,
              ),
              _buildIconButton(
                icon: Icons.camera_alt,
                isCenter: true,
                onPressed: (_isCameraReady && !_isInitializing)
                    ? _onTakePicture
                    : null,
              ),
              _buildIconButton(
                icon: Icons.collections,
                onPressed: _onPickFromGallery,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// PASO 4: VISTA DE RESUMEN (Stateless)
class _SummaryStepView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BodyTrackingProvider>();

    // ✅ Validar que ambas fotos existan
    if (provider.frontalImagePath == null ||
        provider.lateralImagePath == null) {
      return const Scaffold(
        backgroundColor: backgroundColor,
        body: Center(
          child: Text(
            'Cargando fotos...',
            style: TextStyle(fontSize: 16, color: secondaryTextColor),
          ),
        ),
      );
    }

    return Stack(
      children: [
        // ⭐ CONTENIDO PRINCIPAL
        SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Verifica tus fotos',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: primaryColor)),
              const SizedBox(height: 8),
              const Text('Asegúrate que se vean claras antes de guardar.',
                  style: TextStyle(fontSize: 16, color: secondaryTextColor)),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _buildSummaryPhotoCard(
                      imagePath: provider
                          .frontalImagePath!, // ✅ Ya validamos que no es null
                      caption: "Frontal",
                      isValid: provider.isFrontalPhotoValid,
                      onRetake: () => provider.retakeFrontalPhoto(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildSummaryPhotoCard(
                      imagePath: provider
                          .lateralImagePath!, // ✅ Ya validamos que no es null
                      caption: "Lateral",
                      isValid: provider.isLateralPhotoValid,
                      onRetake: () => provider.retakeLateralPhoto(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (provider.canSaveChanges && !provider.isUploading)
                      ? () => provider.saveImagesAndExit(context)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    disabledBackgroundColor: Colors.grey[300],
                  ),
                  child: const Text('Guardar fotos',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ],
    );
  }
}

// --- WIDGETS HELPERS GLOBALES ---

Widget _buildSummaryPhotoCard({
  required String imagePath,
  required String caption,
  required bool isValid,
  required VoidCallback onRetake,
}) {
  final Color buttonColor = isValid ? secondaryTextColor : errorColor;
  final String buttonText = isValid ? "Tomar otra vez" : "Tomar de nuevo";

  return Column(
    children: [
      Stack(
        children: [
          _buildTakenImage(imagePath),
          if (!isValid)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: errorColor,
                  size: 24,
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Text(caption,
          style: const TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: primaryColor)),
      const SizedBox(height: 4),
      TextButton(
        onPressed: onRetake,
        style: TextButton.styleFrom(foregroundColor: buttonColor),
        child: Text(buttonText,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      ),
    ],
  );
}

Widget _buildImagePlaceholder({bool isLoading = false}) {
  return Container(
    height: 350, // Más alto para el preview
    width: double.infinity,
    decoration: BoxDecoration(
      color: placeholderBg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Center(
      child: isLoading
          ? const CircularProgressIndicator(color: primaryColor)
          : const Icon(Icons.image_outlined, size: 100, color: Colors.white),
    ),
  );
}

Widget _buildTakenImage(String imagePath) {
  return Container(
    height: 350,
    constraints: const BoxConstraints(minHeight: 200, maxHeight: 400),
    width: double.infinity,
    decoration: BoxDecoration(
      color: placeholderBg,
      borderRadius: BorderRadius.circular(20),
      image: DecorationImage(
        image: FileImage(File(imagePath)),
        fit: BoxFit.cover,
      ),
    ),
  );
}

Widget _buildRecommendationItem(String text) {
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 7.0, right: 8.0),
        child: Icon(Icons.circle, size: 6, color: secondaryTextColor),
      ),
      Expanded(
        child: Text(
          text,
          style: const TextStyle(
              fontSize: 15, color: secondaryTextColor, height: 1.4),
        ),
      ),
    ],
  );
}

Widget _buildIconButton({
  required IconData icon,
  VoidCallback? onPressed,
  bool isCenter = false,
}) {
  final double size = isCenter ? 80 : 70;
  final Color bgColor = isCenter ? centerButtonBg : iconButtonBg;
  final Color iconColor = isCenter ? centerButtonIcon : iconButtonIcon;
  final double iconSize = isCenter ? 40 : 35;

  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(isCenter ? 25 : 20),
      boxShadow: isCenter
          ? [
              BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4))
            ]
          : [],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(isCenter ? 25 : 20),
        onTap: onPressed,
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    ),
  );
}

class CustomStyledCheckbox extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;
  final Color? inactiveColor;
  final IconData icon;
  final double size;
  final double iconSize;

  const CustomStyledCheckbox({
    Key? key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.icon = Icons.check_rounded,
    this.size = 22,
    this.iconSize = 14,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.elasticOut, // Efecto de rebote sutil
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(size * 0.3), // Proporcional
          border: Border.all(
            color: value
                ? (activeColor ?? primaryColor)
                : (inactiveColor ?? secondaryTextColor.withOpacity(0.4)),
            width: 2,
          ),
        ),
        child: AnimatedScale(
          scale: value ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 200),
          child: Icon(
            icon,
            size: iconSize,
            color: activeColor ?? primaryColor,
          ),
        ),
      ),
    );
  }
}
