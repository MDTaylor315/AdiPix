import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/utils/dialog_helper.dart';
import 'package:adipix/utils/request_handler.dart';
import 'package:adipix/widgets/custom_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  final bool loginMode;
  const LoginScreen({super.key, required this.loginMode});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey =
      GlobalKey<FormState>(); // Clave para el Form
  final TextEditingController phoneController = TextEditingController();

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  final TextEditingController nameController =
      TextEditingController(); // For register (aunque no se usa en el código actual)

  bool _isLogging = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    nameController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_isLogging) return;

    final authService = context.read<AuthService>();

    // ============================================
    // PASO 2: LOGIN automático para obtener datos
    // ============================================
    _isLogging = true;
    final loginResponse = await RequestHandler.handle(
        context,
        () => authService.login(
              email: emailController.text.trim(),
              password: passwordController.text.trim(),
            ),
        showLoading: true, // Oculto, ya que es automático
        showErrorDialog: true);

    if (mounted) setState(() => _isLogging = false);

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
        '¡Bienvenido a Adipix! Toma tu primera foto',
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
        '/app_shell',
        (route) => false,
      );
    }
  }

  Future<void> _verifyMail() async {
    if (_isLogging) return;

    final authService = context.read<AuthService>();

    // ============================================
    // PASO 2: LOGIN automático para obtener datos
    // ============================================
    _isLogging = true;
    final verifyResponse = await RequestHandler.handle(
        context,
        () => authService.verifyMail(
              email: emailController.text.trim(),
            ),
        showLoading: true, // Oculto, ya que es automático
        showErrorDialog: true);

    if (mounted) setState(() => _isLogging = false);

    // ✅ CAMBIO: Verificar no solo nulidad, sino también la propiedad isSuccess
    if (verifyResponse == null ||
        !verifyResponse.isSuccess ||
        !context.mounted) {
      // Nota: RequestHandler.handle ya debería mostrar el error de 'loginResponse'
      return;
    }

    // ✅ CAMBIO (RECOMENDADO): Verificar que 'data' no sea nulo antes de usarlo
    if (verifyResponse.data == null) {
      debugPrint(
          '❌ Login exitoso (2xx) pero no se recibieron datos del usuario.');
      // Mostrar un error genérico al usuario si esto pasa
      return;
    }

    print("data de verificacion: ${verifyResponse.data}");

    if (verifyResponse.data!['existe'] == true) {
      // El correo ya está registrado, proceder al login
      DialogHelper.showErrorDialog(context,
          'El correo ya está registrado. Por favor ingresa uno distinto.');
      return;
    }
    Navigator.pushNamedAndRemoveUntil(
        context,
        '/onboarding',
        arguments: {
          'email': emailController.text,
          'password': passwordController.text,
          'telefono': phoneController.text
        },
        (route) => false);
  }

  bool _checkIfHasInitialPhoto(Map<String, dynamic> responseData) {
    // Tu backend retorna:
    // {
    //   "usuario": {
    //     "firstSession": false  ← false = tiene fotos, true = primera vez
    //   }
    // }
    print("data del usuario: $responseData");
    if (responseData != null) {
      final isFirstSession = responseData['first_session'] ?? true;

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

  @override
  Widget build(BuildContext context) {
    return Form(
      // Envolver todo en un Form para habilitar validación
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Email Field
          CustomTextFormField(
            title: 'Correo electrónico',
            labelText: 'ejemplo@adipix.pe',
            controller: emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 16),
          if (!widget.loginMode)
            Column(
              children: [
                CustomTextFormField(
                  title: 'Número de teléfono',
                  labelText: '987654321',
                  controller: phoneController,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor confirma tu teléfono';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],
            ),

          // Password Field
          CustomTextFormField(
            title: 'Contraseña',
            labelText: '••••••••',
            controller: passwordController,
            isPassword: true,
          ),

          // Confirm Password Field (only in register mode)
          if (!widget.loginMode)
            Column(
              children: [
                const SizedBox(height: 16),
                CustomTextFormField(
                  title: 'Confirmar contraseña',
                  labelText: '••••••••',
                  controller: confirmPasswordController,
                  isPassword: true,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor confirma tu contraseña';
                    }
                    if (value != passwordController.text) {
                      return 'Las contraseñas no coinciden';
                    }
                    return null;
                  },
                ),
              ],
            ),

          // Forgot Password Link (only in login mode)
          if (widget.loginMode)
            Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: EdgeInsets.zero,
                    child: TextButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/forget_password');
                      },
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('¿Olvidaste la contraseña?'),
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 50),

          // Login/Register Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  // Validar el formulario antes de proceder
                  if (!widget.loginMode) {
                    _verifyMail();
                  } else {
                    _login();
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(widget.loginMode ? 'Ingresar' : 'Registrarme'),
            ),
          ),
          const SizedBox(height: 32),

          // Or Login With (puedes agregar más aquí si es necesario)
        ],
      ),
    );
  }
}
