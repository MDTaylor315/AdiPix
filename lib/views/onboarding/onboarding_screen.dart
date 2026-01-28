import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/utils/dialog_helper.dart';
import 'package:adipix/utils/request_handler.dart';
import 'package:adipix/views/onboarding/onboarding_step_age.dart';
import 'package:adipix/views/onboarding/onboarding_step_gender.dart';
import 'package:adipix/views/onboarding/onboarding_step_height.dart';
import 'package:adipix/views/onboarding/onboarding_step_name.dart';
import 'package:adipix/views/onboarding/onboarding_step_weight.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Enum para los géneros
enum Gender { femenino, masculino, otro }

// Enum para las unidades de altura
enum HeightUnit { cm, ftIn }

// Enum para las unidades de peso
enum WeightUnit { kg, lbs }

class OnboardingScreen extends StatefulWidget {
  final String email;
  final String password;
  final String telefono;

  const OnboardingScreen(
      {super.key,
      required this.email,
      required this.password,
      required this.telefono});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Variables para almacenar los datos del usuario
  Gender? _selectedGender;
  DateTime? _dateOfBirth;
  int? _calculatedAge;
  double? _height;
  HeightUnit _heightUnit = HeightUnit.cm;
  double? _weight;
  WeightUnit _weightUnit = WeightUnit.kg;
  String _userName = '';

  bool _isRegistering = false;
  bool _isCurrentStepValid = false;

  @override
  void initState() {
    super.initState();
    _pageController.addListener(() {
      setState(() {
        _currentPage = _pageController.page!.round();
        _validateCurrentStep();
      });
    });
    _validateCurrentStep();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _validateCurrentStep() {
    setState(() {
      switch (_currentPage) {
        case 0: // Género
          _isCurrentStepValid = _selectedGender != null;
          break;
        case 1: // Fecha de Nacimiento
          _isCurrentStepValid = _dateOfBirth != null;
          break;
        case 2: // Altura
          _isCurrentStepValid = _height != null && _height! > 0;
          break;
        case 3: // Peso
          _isCurrentStepValid = _weight != null && _weight! > 0;
          break;
        case 4: // Nombre
          _isCurrentStepValid = _userName.isNotEmpty;
          break;
        default:
          _isCurrentStepValid = false;
      }
    });
  }

  void _nextPage() {
    if (_isCurrentStepValid) {
      if (_currentPage < 4) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeIn,
        );
      } else {
        _completeOnboarding();
      }
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  // ============================================
  // Helper: Convertir unidades a índices
  // ============================================
  int _getUnitIndex(String unit) {
    switch (unit) {
      case 'cm':
        return 1;
      case 'ftIn':
        return 2;
      case 'kg':
        return 3;
      case 'lbs':
        return 4;
      default:
        return 0;
    }
  }

  // ============================================
  // ✅ Completar onboarding: REGISTRAR + LOGIN
  // ============================================
  Future<void> _completeOnboarding() async {
    if (_isRegistering) return;

    final authService = context.read<AuthService>();

    final additionalData = {
      'nombre': _userName,
      'sexo': (_selectedGender.toString().split('.').last)
          .substring(0, 1)
          .toUpperCase(),
      'fechaNacimiento': _dateOfBirth?.toIso8601String(),
      'altura': _height,
      'sisAltura': _getUnitIndex(_heightUnit.toString().split('.').last),
      'peso': _weight,
      'sisPeso': _getUnitIndex(_weightUnit.toString().split('.').last),
      'alias': _userName
    };

    debugPrint(
        "📝 Registrando: ${widget.email}, ${widget.password}, $additionalData");

    setState(() => _isRegistering = true);

    // ============================================
    // PASO 1: REGISTRAR usuario
    // ============================================
    final registerResponse = await RequestHandler.handle(
      context,
      () => authService.register(
        email: widget.email,
        password: widget.password,
        name: _userName,
        telefono: widget.telefono,
        additionalData: additionalData,
      ),
      showLoading: true,
    );

    // ✅ CAMBIO: Verificar no solo nulidad, sino también la propiedad isSuccess
    if (registerResponse == null ||
        !registerResponse.isSuccess ||
        !context.mounted) {
      if (mounted) setState(() => _isRegistering = false);
      // Nota: RequestHandler.handle ya debería mostrar el error de 'registerResponse'
      return;
    }

    debugPrint('✅ Registro exitoso. Haciendo login automático...');

    // ============================================
    // PASO 2: LOGIN automático para obtener datos
    // ============================================
    final loginResponse = await RequestHandler.handle(
      context,
      () => authService.login(
        email: widget.email,
        password: widget.password,
      ),
      showLoading: false, // Oculto, ya que es automático
    );

    if (mounted) setState(() => _isRegistering = false);

    // ✅ CAMBIO: Verificar no solo nulidad, sino también la propiedad isSuccess
    if (loginResponse == null || !loginResponse.isSuccess || !context.mounted) {
      // Nota: RequestHandler.handle ya debería mostrar el error de 'loginResponse'
      return;
    }

    // ✅ CAMBIO (RECOMENDADO): Verificar que 'data' no sea nulo antes de usarlo
    if (loginResponse.data == null) {
      debugPrint(
          '❌ Login exitoso (2xx) pero no se recibieron datos del usuario.');
      // Mostrar un error genérico al usuario si esto pasa
      return;
    }

    // ✅ Guardar usuario desde LOGIN
    authService.setUserFromResponse(loginResponse.data!);

    // ============================================
    // PASO 3: Verificar si tiene foto inicial
    // ============================================
    final hasInitialPhoto = _checkIfHasInitialPhoto(loginResponse.data!);

    if (!hasInitialPhoto) {
      // Primera vez - ir a tomar foto
      debugPrint('📸 Primera sesión: ir a body_track');

      DialogHelper.showSuccessSnackbar(
        context,
        '¡Bienvenido a Adipix! Toma tu primera foto 📸',
      );

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/body_track',
        (route) => false,
      );
    } else {
      // Ya tiene fotos - ir a home
      debugPrint('🏠 Usuario con fotos: ir a home');

      DialogHelper.showSuccessSnackbar(
        context,
        '¡Bienvenido de vuelta! 🎉',
      );

      Navigator.of(context).pushNamedAndRemoveUntil(
        '/home',
        (route) => false,
      );
    }
  }

  // ============================================
  // ✅ Verificar si tiene foto inicial
  // ============================================
  bool _checkIfHasInitialPhoto(Map<String, dynamic> responseData) {
    // Tu backend retorna:
    // {
    //   "usuario": {
    //     "firstSession": false  ← false = tiene fotos, true = primera vez
    //   }
    // }

    if (responseData['usuario'] != null) {
      final usuario = responseData['usuario'] as Map<String, dynamic>;
      final isFirstSession = usuario['first_session'] ?? true;

      debugPrint('📊 first_session: $isFirstSession');

      // Retornar el INVERSO:
      // firstSession = true  → NO tiene foto → return false
      // firstSession = false → SÍ tiene foto → return true
      return !isFirstSession;
    }

    // Si no viene el campo, asumir primera sesión
    debugPrint('⚠️ No se encontró campo "usuario" en respuesta');
    return false;
  }

  // ============================================
  // UI: Paso con botón
  // ============================================
  Widget _buildStepWithButton(
    Widget stepContent,
    bool isValid, {
    bool isFinal = false,
  }) {
    return SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          stepContent,
          Padding(
            padding: EdgeInsets.fromLTRB(
              24.0,
              30.0,
              24.0,
              MediaQuery.of(context).padding.bottom + 20,
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (isValid && !_isRegistering) ? _nextPage : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  disabledBackgroundColor: AppTheme.unselected,
                ),
                child: _isRegistering
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(
                        isFinal ? 'Finalizar' : 'Continuar',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              left: 24,
              right: 24,
              bottom: 20,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _currentPage == 0
                    ? const SizedBox(width: 44)
                    : OutlinedButton(
                        onPressed: _isRegistering ? null : _previousPage,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(8),
                          minimumSize: const Size(44, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new,
                          size: 20,
                          color: Colors.black,
                        ),
                      ),
                _currentPage == 0
                    ? const SizedBox(width: 44)
                    : const SizedBox.shrink(),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.transparent),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                // Paso 0: Género
                _buildStepWithButton(
                  OnboardingStepGender(
                    selectedGender: _selectedGender,
                    onChanged: (gender) {
                      setState(() => _selectedGender = gender);
                      _validateCurrentStep();
                    },
                  ),
                  _isCurrentStepValid,
                ),
                // Paso 1: Edad
                _buildStepWithButton(
                  OnboardingStepAge(
                    initialDateOfBirth: _dateOfBirth,
                    onChanged: (dob, age) {
                      setState(() {
                        _dateOfBirth = dob;
                        _calculatedAge = age;
                      });
                      _validateCurrentStep();
                    },
                  ),
                  _isCurrentStepValid,
                ),
                // Paso 2: Altura
                _buildStepWithButton(
                  OnboardingStepHeight(
                    initialHeight: _height,
                    initialUnit: _heightUnit,
                    onChanged: (height, unit) {
                      setState(() {
                        _height = height;
                        _heightUnit = unit;
                      });
                      _validateCurrentStep();
                    },
                  ),
                  _isCurrentStepValid,
                ),
                // Paso 3: Peso
                _buildStepWithButton(
                  OnboardingStepWeight(
                    initialWeight: _weight,
                    initialUnit: _weightUnit,
                    onChanged: (weight, unit) {
                      setState(() {
                        _weight = weight;
                        _weightUnit = unit;
                      });
                      _validateCurrentStep();
                    },
                  ),
                  _isCurrentStepValid,
                ),
                // Paso 4: Nombre (final)
                _buildStepWithButton(
                  OnboardingStepName(
                    initialName: _userName,
                    onChanged: (name) {
                      setState(() => _userName = name);
                      _validateCurrentStep();
                    },
                  ),
                  _isCurrentStepValid,
                  isFinal: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
