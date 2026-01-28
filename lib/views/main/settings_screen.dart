import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/utils/dialog_helper.dart';
import 'package:adipix/utils/request_handler.dart';
import 'package:adipix/widgets/custom_text_form_field.dart';
import 'package:flutter/material.dart';

import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/widgets/custom_text_form_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const SettingsMainView(),
        );
      },
    );
  }
}

// ===============================
// MAIN VIEW - AHORA STATEFUL
// ===============================

class SettingsMainView extends StatefulWidget {
  const SettingsMainView({super.key});

  @override
  State<SettingsMainView> createState() => _SettingsMainViewState();
}

class _SettingsMainViewState extends State<SettingsMainView> {
  bool _isExiting = false;

  /*Future<void> _logout() async {
    if (_isExiting) return;

    final authService = context.read<AuthService>();

    _isExiting = true;

    final logoutResponse = await RequestHandler.handle(
      context,
      () => authService.logout(), // ✅ Ahora devuelve ApiResponse<void>
      showLoading: true,
      showErrorDialog: true,
    );

    if (mounted) setState(() => _isExiting = false);

    if (logoutResponse == null ||
        !logoutResponse.isSuccess ||
        !context.mounted) {
      return;
    }

    DialogHelper.showSuccessSnackbar(
      context,
      'Sesión cerrada correctamente',
    );

    Navigator.of(context).pushNamedAndRemoveUntil(
      '/auth',
      (route) => false,
    );
  }*/

  Future<void> _logout() async {
    if (_isExiting) return;

    final authService = context.read<AuthService>();
    authService.altLogout();

    DialogHelper.showSuccessSnackbar(
      context,
      'Sesión cerrada correctamente',
    );

    Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
      '/auth',
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24.0),
      children: [
        const SizedBox(height: 20),
        Text(
          'Ajustes',
          style: AppTheme.lightTheme.textTheme.headlineLarge,
        ),
        const SizedBox(height: 24),
        _buildProfileSection(context),
        const SizedBox(height: 24),
        ..._buildAccountOptions(context),
      ],
    );
  }

  // En lib/views/main/settings_screen.dart, dentro de _SettingsMainViewState

  Widget _buildProfileSection(BuildContext context) {
    // --- INICIO DE LA MODIFICACIÓN ---
    // 1. Obtenemos el AuthService
    final authService = context.read<AuthService>();
    final user = authService.user;

    // 2. Obtenemos los datos con valores por defecto si son nulos
    // ⚠️ Asegúrate de que las propiedades se llamen 'nombre' y 'email'
    final String nombre = user?.alias ?? 'Usuario';
    final String email = user?.email ?? 'Sin email';

    // 3. Calculamos la inicial
    final String inicial = (nombre.isNotEmpty && nombre != 'Usuario')
        ? nombre[0].toUpperCase()
        : '?';
    // --- FIN DE LA MODIFICACIÓN ---

    return InkWell(
      onTap: () {
        /*
       IMPLEMENTAR
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => const EditProfileScreen(),
          ),
        );*/
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.greyBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Center(
                // <-- Se quitó el 'const'
                child: Text(
                  inicial, // <-- CAMBIO
                  style: const TextStyle(
                    // <-- 'const' movido aquí
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              // <-- Se quitó el 'const'
              child: Column(
                // <-- Se quitó el 'const'
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre, // <-- CAMBIO
                    style: const TextStyle(
                      // <-- 'const' movido aquí
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4), // <-- Se añadió 'const'
                  Text(
                    email, // <-- CAMBIO
                    style: const TextStyle(
                      // <-- 'const' movido aquí
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit,
              // color: AppTheme.primaryColor,
              color: Colors.transparent,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAccountOptions(BuildContext context) {
    final options = [
      /*
     IMPLEMENTAR
      {
        'icon': Icons.lock,
        'title': 'Cambiar contraseña',
        'color': AppTheme.primaryColor,
        'screen': const ChangePasswordScreen(),
      },*/
      {
        'icon': Icons.logout,
        'title': 'Cerrar sesión',
        'color': AppTheme.primaryColor,
        'screen': null,
      },
    ];

    return options.map((option) {
      return _buildSettingsTile(
        context,
        icon: option['icon'] as IconData,
        title: option['title'] as String,
        iconColor: option['color'] as Color,
        onTap: () {
          if (option['screen'] != null) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => option['screen'] as Widget,
              ),
            );
          } else if (option['title'] == 'Cerrar sesión') {
            _showLogoutDialog(context);
          }
        },
      );
    }).toList();
  }

  Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.greyBorder),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: iconColor ?? AppTheme.primaryColor,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              )
            : null,
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey,
        ),
        onTap: onTap,
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    final Color primaryColor = AppTheme.primaryColor;
    final Color lightBgColor = const Color(0xFFEAF1F5);

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: lightBgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          title: Text(
            'Cerrar sesión',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: primaryColor,
              fontSize: 22,
            ),
          ),
          content: const Text(
            '¿Seguro que deseas salir de tu cuenta?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
          actionsPadding:
              const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          actionsAlignment: MainAxisAlignment.spaceEvenly,
          actions: <Widget>[
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: BorderSide(color: primaryColor, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              ),
              child: const Text('Cancelar',
                  style: TextStyle(fontWeight: FontWeight.w500)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _logout();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                elevation: 0,
              ),
              child: const Text('Cerrar sesión',
                  style: TextStyle(fontWeight: FontWeight.w500)),
            ),
          ],
        );
      },
    );
  }
}

// Pantalla de ejemplo: Editar perfil

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  String _nombre = 'Nick';
  String _email = 'ejemplo@apidix.pe';
  String _genero = 'Masculino';
  String _edad = '22';
  String _altura = '177 cm';
  String _peso = '70 kg';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header con botón atrás
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),

            // Contenido con scroll
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mi perfil',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF003366),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Nombre
                      _buildLabel('Nombre'),
                      const SizedBox(height: 8),
                      _buildTextField(
                        initialValue: _nombre,
                        onChanged: (value) => _nombre = value,
                      ),
                      const SizedBox(height: 24),

                      // Correo electrónico
                      _buildLabel('Correo electrónico'),
                      const SizedBox(height: 8),
                      _buildTextField(
                        initialValue: _email,
                        onChanged: (value) => _email = value,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 24),

                      // Género y Edad
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Género'),
                                const SizedBox(height: 8),
                                _buildDropdown(
                                    value: _genero,
                                    items: ['Masculino', 'Femenino', 'Otro'],
                                    onChanged: null,
                                    isDropdown: false),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Edad'),
                                const SizedBox(height: 8),
                                _buildDropdown(
                                    value: _edad,
                                    items:
                                        List.generate(83, (i) => '${i + 18}'),
                                    onChanged: null,
                                    isDropdown: false),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Altura y Peso actual
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Altura'),
                                const SizedBox(height: 8),
                                _buildDropdown(
                                  value: _altura,
                                  items: List.generate(
                                    101,
                                    (i) => '${i + 140} cm',
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _altura = value!;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildLabel('Peso actual'),
                                const SizedBox(height: 8),
                                _buildDropdown(
                                  value: _peso,
                                  items: List.generate(
                                    151,
                                    (i) => '${i + 40} kg',
                                  ),
                                  onChanged: (value) {
                                    setState(() {
                                      _peso = value!;
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 40),

                      // Botón Guardar cambios
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            if (_formKey.currentState!.validate()) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Perfil actualizado'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.of(context).pop();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE8F4F8),
                            foregroundColor: const Color(0xFF9E9E9E),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Guardar cambios',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: Color(0xFF003366),
      ),
    );
  }

  Widget _buildTextField({
    required String initialValue,
    required Function(String) onChanged,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      initialValue: initialValue,
      onChanged: onChanged,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF003366)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
    );
  }

  Widget _buildDropdown(
      {required String value,
      required List<String> items,
      Function(String?)? onChanged,
      bool isDropdown = true}) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF003366)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      icon: Icon(Icons.keyboard_arrow_down,
          color: isDropdown ? Color(0xFF003366) : Colors.transparent),
      items: items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  // 2. Variables de estado para los íconos del ojo
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  final TextEditingController _oldPasswordController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    super.dispose();
    _oldPasswordController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Color de fondo claro
      backgroundColor: const Color(0xFFF8F9FA),
      // 3. AppBar minimalista

      // 4. Usamos SingleChildScrollView en lugar de ListView para este layout
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: 20,
            ),
            // 5. Título movido al body
            const Text(
              'Cambiar contraseña',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 32.0),

            // 6. Campos de contraseña con el nuevo estilo

            CustomTextFormField(
              title: 'Contraseña actual',
              labelText: '••••••••',
              controller: _oldPasswordController,
              isPassword: true,
            ),
            const SizedBox(height: 24.0),

            CustomTextFormField(
              title: 'Nueva contraseña',
              labelText: '••••••••',
              controller: _passwordController,
              isPassword: true,
            ),
            const SizedBox(height: 24.0),

            // Tu código decía 'Confirmar contraseña', la imagen 'Confirmar nueva contraseña'
            CustomTextFormField(
              title: 'Confirmar nueva contraseña',
              labelText: '••••••••',
              controller: _confirmPasswordController,
              isPassword: true,
            ),

            const SizedBox(height: 40.0),

            // 7. Botón estilizado como en la imagen (deshabilitado)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                // null para estado deshabilitado
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[200], // Fondo gris claro
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Guardar cambios', // Texto de la imagen
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey[500], // Texto gris
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 8. Widget helper para crear los campos de contraseña
  Widget _buildPasswordTextField({
    required String label,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Etiqueta (label) va *afuera* del campo
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            color: Colors.black.withOpacity(0.7),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8.0),
        // Campo de texto
        TextFormField(
          obscureText: obscureText,
          decoration: InputDecoration(
            // Ícono del ojo para mostrar/ocultar
            suffixIcon: IconButton(
              icon: Icon(
                obscureText
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: Colors.grey[600],
              ),
              onPressed: onToggleVisibility,
            ),
            // Estilos del borde y fondo
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.0),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              borderSide: BorderSide(color: Colors.grey[300]!, width: 1.0),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.0),
              // Un color de acento al enfocar
              borderSide:
                  const BorderSide(color: Colors.blueAccent, width: 2.0),
            ),
            contentPadding:
                const EdgeInsets.symmetric(vertical: 16.0, horizontal: 16.0),
          ),
        ),
      ],
    );
  }
}
