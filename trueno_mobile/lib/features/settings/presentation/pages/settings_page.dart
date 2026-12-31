import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:trueno_mobile/core/constants/app_constants.dart';
import 'package:trueno_mobile/core/services/update_dialog.dart';
import 'package:trueno_mobile/core/services/update_service.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';
import 'package:trueno_mobile/features/auth/presentation/providers/auth_provider.dart';

/// Pantalla de Perfil y Configuración inspirada en el diseño CEOS.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final _telefonoController = TextEditingController();

  String _appVersion = '...';
  bool _biometriaHabilitada = false;
  bool _cargandoBiometria = false;
  bool _guardandoPerfil = false;
  bool _inicializado = false;

  @override
  void initState() {
    super.initState();
    _cargarVersion();
    _cargarEstadoBiometria();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _telefonoController.dispose();
    super.dispose();
  }

  /// Llena los controladores con los datos del usuario (solo la primera vez).
  void _sincronizarControladores(AuthProvider auth) {
    if (_inicializado) return;
    final user = auth.user;
    if (user != null) {
      _nombreController.text = user.nombre;
      _telefonoController.text = user.telefono ?? '';
      _inicializado = true;
    }
  }

  Future<void> _cargarVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() => _appVersion = '${info.version} (${info.buildNumber})');
  }

  Future<void> _cargarEstadoBiometria() async {
    final auth = context.read<AuthProvider>();
    final habilitada = await auth.isBiometricEnabled();
    if (mounted) {
      setState(() => _biometriaHabilitada = habilitada);
    }
  }

  /// Guarda los cambios del perfil (nombre y teléfono).
  Future<void> _guardarPerfil() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _guardandoPerfil = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.actualizarPerfil(
      nombre: _nombreController.text.trim(),
      telefono: _telefonoController.text.trim(),
    );
    setState(() => _guardandoPerfil = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? 'Perfil actualizado correctamente'
              : auth.error?.message ?? 'Error al actualizar el perfil',),
          backgroundColor: ok ? AppTheme.success : AppTheme.danger,
        ),
      );
    }
  }

  Future<void> _toggleBiometria(bool valor) async {
    setState(() => _cargandoBiometria = true);
    final auth = context.read<AuthProvider>();
    await auth.persistBiometricEnabled(valor);
    if (mounted) {
      setState(() {
        _biometriaHabilitada = valor;
        _cargandoBiometria = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(valor
              ? 'Biometría habilitada. Podrás entrar con tu huella.'
              : 'Biometría deshabilitada.',),
          backgroundColor: valor ? AppTheme.success : AppTheme.textSecondary,
        ),
      );
    }
  }

  void _mostrarDialogoLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.logout, color: AppTheme.danger),
            SizedBox(width: 8),
            Text('¿Cerrar Sesión?', style: TextStyle(color: AppTheme.textPrimary)),
          ],
        ),
        content: const Text(
          'Tendrás que ingresar tus credenciales para volver a entrar.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthProvider>().logout();
              context.go(AppRoutes.login);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            child: const Text('Cerrar Sesión', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final nombre = user?.nombre ?? 'Usuario';
    final username = user?.username ?? '';
    final esAdmin = user?.rol == 'admin';

    // Sincronizar controladores con los datos del usuario (primera vez)
    _sincronizarControladores(auth);

    return Scaffold(
      backgroundColor: AppTheme.surfaceDark,
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        backgroundColor: AppTheme.surfaceElevated,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.home),
          tooltip: 'Volver',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // === Tarjeta de cabecera con avatar ===
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: AppTheme.brandPrimary.withValues(alpha: 0.15),
                      child: Text(
                        nombre.isNotEmpty ? nombre[0].toUpperCase() : '?',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.brandPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      nombre,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '@$username',
                      style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    // Badge de rol
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: (esAdmin ? AppTheme.purple : AppTheme.brandPrimary).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: (esAdmin ? AppTheme.purple : AppTheme.brandPrimary).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            esAdmin ? Icons.admin_panel_settings : Icons.storefront,
                            size: 14,
                            color: esAdmin ? AppTheme.purple : AppTheme.brandPrimary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            esAdmin ? 'Administrador' : 'Vendedor',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: esAdmin ? AppTheme.purple : AppTheme.brandPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // === Sección: Datos Personales (editables) ===
              _buildSectionTitle('Datos Personales'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nombreController,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo *',
                        hintText: 'El nombre que aparece en la app',
                        prefixIcon: Icon(Icons.person_outline, size: 20),
                        helperText: 'Se muestra en el saludo y la cabecera del perfil',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'El nombre es obligatorio';
                        }
                        if (v.trim().length < 2) {
                          return 'El nombre debe tener al menos 2 caracteres';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _telefonoController,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Teléfono',
                        hintText: '71234567',
                        prefixIcon: Icon(Icons.phone_outlined, size: 20),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _guardandoPerfil ? null : _guardarPerfil,
                        icon: _guardandoPerfil
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF052E16),
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(_guardandoPerfil ? 'Guardando...' : 'Guardar Cambios'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandPrimary,
                          foregroundColor: const Color(0xFF052E16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // === Sección: Seguridad ===
              _buildSectionTitle('Seguridad'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: SwitchListTile(
                  secondary: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.brandPrimary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.fingerprint, color: AppTheme.brandPrimary),
                  ),
                  title: const Text(
                    'Desbloqueo biométrico',
                    style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  ),
                  subtitle: Text(
                    _biometriaHabilitada
                        ? 'Entra con tu huella o rostro'
                        : 'Habilita el acceso rápido con biometría',
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  value: _biometriaHabilitada,
                  activeThumbColor: AppTheme.brandPrimary,
                  onChanged: _cargandoBiometria ? null : _toggleBiometria,
                ),
              ),
              const SizedBox(height: 24),

              // === Sección: Acerca de ===
              _buildSectionTitle('Acerca de'),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.info.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.info_outline, color: AppTheme.info),
                      ),
                      title: const Text(
                        'Versión de la app',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      subtitle: Text(
                        _appVersion,
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: Text(
                        AppConstants.apiBaseUrl.replaceFirst('https://', ''),
                        style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                      ),
                    ),
                    const Divider(height: 1, color: AppTheme.borderSubtle),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.brandPrimary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.system_update_alt, color: AppTheme.brandPrimary),
                      ),
                      title: const Text(
                        'Comprobar actualizaciones',
                        style: TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      subtitle: const Text(
                        'Busca nuevas versiones disponibles',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 20, color: AppTheme.textMuted),
                      onTap: () async {
                        final res = await UpdateService().verificarActualizacion();
                        if (!context.mounted) return;
                        if (res.hayActualizacion) {
                          await UpdateDialog.mostrar(context, res);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                res.mensaje ?? 'Ya tienes la versión más reciente',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // === Botón Cerrar Sesión ===
              OutlinedButton.icon(
                onPressed: () => _mostrarDialogoLogout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar Sesión'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.danger,
                  side: const BorderSide(color: AppTheme.danger),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
      ),
    );
  }
}
