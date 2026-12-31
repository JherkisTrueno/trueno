import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';
import 'package:go_router/go_router.dart';

/// Pantalla de configuración y uso de biometría.
class BiometricSetupPage extends StatefulWidget {
  const BiometricSetupPage({super.key});

  @override
  State<BiometricSetupPage> createState() => _BiometricSetupPageState();
}

class _BiometricSetupPageState extends State<BiometricSetupPage> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isLoading = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;
  String? _message;
  List<String> _availableBiometrics = [];

  AuthProvider get _auth => context.read<AuthProvider>();

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final available = await _localAuth.canCheckBiometrics;
    final availableTypes = await _localAuth.getAvailableBiometrics();
    final enabled = await _auth.isBiometricEnabled(); // método del repository
    setState(() {
      _biometricAvailable = available;
      _availableBiometrics = availableTypes.map((b) => b.toString()).toList();
      _biometricEnabled = enabled;
    });
  }

  Future<void> _toggleBiometric() async {
    if (_biometricEnabled) {
      // Deshabilitar
      setState(() {
        _isLoading = true;
        _message = null;
      });
      await _auth.persistBiometricEnabled(false);
      setState(() {
        _biometricEnabled = false;
        _isLoading = false;
        _message = 'Biometría deshabilitada';
      });
    } else {
      // Habilitar: autenticar primero
      setState(() {
        _isLoading = true;
        _message = null;
      });
      try {
        final authenticated = await _localAuth.authenticate(
          localizedReason: 'Habilita biometría para acceso rápido a ${AppConstants.appName}',
          options: const AuthenticationOptions(
            biometricOnly: false,
            stickyAuth: true,
          ),
        );
        if (authenticated) {
          await _auth.persistBiometricEnabled(true);
          setState(() {
            _biometricEnabled = true;
            _isLoading = false;
            _message = 'Biometría habilitada correctamente';
          });
        } else {
          setState(() {
            _isLoading = false;
            _message = 'Autenticación biométrica fallida';
          });
        }
      } catch (_) {
        setState(() {
          _isLoading = false;
          _message = 'Error al configurar biometría';
        });
      }
    }
  }

  Future<void> _authenticateWithBiometric() async {
    setState(() {
      _isLoading = true;
      _message = null;
    });
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Accede a ${AppConstants.appName}',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      setState(() {
        _isLoading = false;
      });
      if (authenticated && mounted) {
        context.go(AppRoutes.home);
      } else if (mounted) {
        setState(() {
          _message = 'Autenticación fallida. Intenta de nuevo.';
        });
      }
    } catch (_) {
      setState(() {
        _isLoading = false;
        _message = 'Error de autenticación';
      });
    }
  }

  String get _biometricTypeLabel {
    if (_availableBiometrics.contains('fingerprint')) return 'Huella dactilar';
    if (_availableBiometrics.contains('face')) return 'Reconocimiento facial';
    if (_availableBiometrics.contains('iris')) return 'Iris';
    return 'Biometría del dispositivo';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Biometría'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  _biometricEnabled
                      ? Icons.fingerprint
                      : Icons.fingerprint,
                  size: 80,
                  color: _biometricEnabled
                      ? AppTheme.brandPrimary
                      : Colors.grey[600],
                ),
                const SizedBox(height: 16),
                Text(
                  _biometricEnabled
                      ? 'Biometría habilitada'
                      : 'Configurar biometría',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                if (!_biometricAvailable)
                  Text(
                    'Tu dispositivo no cuenta con biometría disponible',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  )
                else
                  Text(
                    'Usa $_biometricTypeLabel para acceder rápidamente',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                const SizedBox(height: 32),

                // Mensaje de estado
                if (_message != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (_message?.contains('fallida') == true ||
                              _message?.contains('Error') == true)
                          ? Colors.red.withOpacity(0.2)
                          : AppTheme.brandPrimary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: (_message?.contains('fallida') == true ||
                                _message?.contains('Error') == true)
                            ? Colors.red.withOpacity(0.5)
                            : AppTheme.brandPrimary.withOpacity(0.5),
                      ),
                    ),
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: (_message?.contains('fallida') == true ||
                                _message?.contains('Error') == true)
                            ? Colors.redAccent
                            : AppTheme.brandPrimary,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                if (_message != null) const SizedBox(height: 16),

                // Botón principal
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading || !_biometricAvailable ? null : _toggleBiometric,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _biometricEnabled
                          ? Colors.grey[700]
                          : AppTheme.brandPrimary,
                      foregroundColor: Colors.black,
                      disabledBackgroundColor: Colors.grey[800],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            _biometricEnabled
                                ? 'Deshabilitar biometría'
                                : 'Habilitar $_biometricTypeLabel',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Botón usar biometría para entrar
                if (_biometricEnabled)
                  SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _authenticateWithBiometric,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.brandPrimary,
                        side: const BorderSide(color: AppTheme.brandPrimary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Usar biometría para entrar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                // Volver al login
                TextButton(
                  onPressed: _isLoading ? null : () => context.pop(),
                  child: const Text(
                    'Volver al inicio de sesión',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.brandPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
