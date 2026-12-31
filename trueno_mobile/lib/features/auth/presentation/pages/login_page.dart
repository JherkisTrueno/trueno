import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';

/// Pantalla de inicio de sesión inspirada en el diseño CEOS.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _demoraDetectada = false;
  Timer? _demoraTimer;

  AuthProvider get _auth => context.read<AuthProvider>();

  @override
  void dispose() {
    _demoraTimer?.cancel();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _demoraDetectada = false;
    });

    // Mostrar mensaje de "conectando" si tarda más de 5 segundos (como CEOS)
    _demoraTimer?.cancel();
    _demoraTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _auth.isLoading) {
        setState(() => _demoraDetectada = true);
      }
    });

    final success = await _auth.login(
      _usernameController.text,
      _passwordController.text,
    );

    _demoraTimer?.cancel();

    if (!mounted) return;

    if (success) {
      context.go(AppRoutes.home);
    }
    // El error se muestra desde _auth.error en el build
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _auth.isLoading;
    final error = _auth.error;

    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // === Logo de la tienda ===
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: AppTheme.brandPrimary.withValues(alpha: 0.45),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.brandPrimary.withValues(alpha: 0.25),
                              blurRadius: 28,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            'assets/images/trueno_logo.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              color: AppTheme.surfaceElevated,
                              child: const Icon(
                                Icons.bolt,
                                size: 48,
                                color: AppTheme.brandPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // === Nombre y subtítulo ===
                    const Center(
                      child: Text(
                        'TRUENO MOTORS',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          color: AppTheme.chrome,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Center(
                      child: Text(
                        'Sistema de Inventario y Ventas · Uyuni',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),

                    // === Mensaje de error amigable ===
                    if (error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.danger.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_rounded,
                                color: AppTheme.danger, size: 20,),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                error.message,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // === Campo Usuario ===
                    TextFormField(
                      controller: _usernameController,
                      textInputAction: TextInputAction.next,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'Usuario',
                        hintText: 'ej. vendedor1',
                        prefixIcon: Icon(Icons.person_outline, size: 20),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return 'Ingresa tu usuario';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // === Campo Contraseña con toggle mostrar/ocultar ===
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Ingresa tu contraseña';
                        }
                        return null;
                      },
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    const SizedBox(height: 28),

                    // === Botón Iniciar Sesión con spinner ===
                    SizedBox(
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _submit,
                        child: isLoading
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF052E16),
                                  ),
                                ),
                              )
                            : const Text('Iniciar Sesión'),
                      ),
                    ),

                    // === Mensaje de demora (como CEOS) ===
                    if (isLoading && _demoraDetectada) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'Conectando con el servidor, esto puede tardar unos segundos...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),

                    // === Nota al pie ===
                    const Text(
                      'Acceso solo para vendedores de Trueno Motors',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
