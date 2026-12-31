import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trueno_mobile/core/services/update_service.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';

/// Diálogo de actualización in-app:
/// - Si `urlDescarga` termina en `.apk`, descarga con barra de progreso y abre el instalador nativo.
/// - Mantiene opción de copiar el enlace como respaldo.
/// - Si es obligatoria, bloquea el cierre hasta actualizar.
class UpdateDialog {
  UpdateDialog._();

  static Future<bool> mostrar(
    BuildContext context,
    UpdateCheckResult resultado,
  ) async {
    if (!resultado.hayActualizacion) return false;

    final esObligatoria = resultado.obligatoria;

    return await showDialog<bool>(
          context: context,
          barrierDismissible: !esObligatoria,
          builder: (ctx) => _UpdateDialogBody(resultado: resultado),
        ) ??
        false;
  }
}

class _UpdateDialogBody extends StatefulWidget {
  final UpdateCheckResult resultado;
  const _UpdateDialogBody({required this.resultado});

  @override
  State<_UpdateDialogBody> createState() => _UpdateDialogBodyState();
}

class _UpdateDialogBodyState extends State<_UpdateDialogBody> {
  bool _descargando = false;
  double _progreso = 0;
  String? _errorDescarga;

  bool get _esApkDirecto {
    final url = widget.resultado.urlDescarga?.toLowerCase() ?? '';
    return url.endsWith('.apk') || url.contains('.apk?');
  }

  Future<void> _descargarEInstalar() async {
    final url = widget.resultado.urlDescarga;
    if (url == null || url.isEmpty) return;

    setState(() {
      _descargando = true;
      _progreso = 0;
      _errorDescarga = null;
    });

    final err = await UpdateService().descargarEInstalarApk(
      url,
      onProgress: (p) {
        if (mounted) setState(() => _progreso = p);
      },
    );

    if (!mounted) return;
    setState(() {
      _descargando = false;
      _errorDescarga = err;
    });
  }

  Future<void> _copiarEnlace() async {
    final url = widget.resultado.urlDescarga ??
        'https://github.com/JherkisTrueno/trueno/releases/latest';
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Enlace copiado. Ábrelo en tu navegador para descargar el APK.'),
        backgroundColor: AppTheme.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.resultado;
    final esObligatoria = r.obligatoria;

    return PopScope(
      canPop: !esObligatoria,
      child: AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(
              esObligatoria ? Icons.system_update_alt : Icons.update,
              color: esObligatoria ? AppTheme.warning : AppTheme.brandPrimary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                esObligatoria ? 'Actualización Requerida' : 'Actualización Disponible',
                style: const TextStyle(
                  color: AppTheme.chrome,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              esObligatoria
                  ? 'Debes actualizar la app para continuar usando Trueno Motors.'
                  : 'Hay una nueva versión de Trueno Motors disponible.',
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 14),
            _filaVersion('Versión actual', r.versionActual),
            if (r.versionNueva != null) _filaVersion('Versión nueva', r.versionNueva!),
            if (r.versionMinima != null) _filaVersion('Versión mínima', r.versionMinima!),
            if (_descargando) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _progreso > 0 ? _progreso : null,
                color: AppTheme.brandPrimary,
                backgroundColor: AppTheme.surfaceContainer,
              ),
              const SizedBox(height: 6),
              Text(
                _progreso > 0
                    ? 'Descargando APK... ${(_progreso * 100).toStringAsFixed(0)}%'
                    : 'Iniciando descarga...',
                style: const TextStyle(color: AppTheme.brandAccent, fontSize: 12),
              ),
            ],
            if (_errorDescarga != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorDescarga!,
                style: const TextStyle(color: AppTheme.danger, fontSize: 12),
              ),
            ],
            if (!_esApkDirecto && r.urlDescarga != null && r.urlDescarga!.isNotEmpty) ...[
              const SizedBox(height: 10),
              SelectableText(
                r.urlDescarga!,
                style: const TextStyle(color: AppTheme.info, fontSize: 11),
              ),
            ],
          ],
        ),
        actions: [
          if (!esObligatoria && !_descargando)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Más tarde', style: TextStyle(color: AppTheme.textSecondary)),
            ),
          if (!_descargando && _esApkDirecto)
            ElevatedButton.icon(
              onPressed: _descargarEInstalar,
              icon: const Icon(Icons.system_update),
              label: const Text('Actualizar ahora'),
              style: ElevatedButton.styleFrom(
                backgroundColor: esObligatoria ? AppTheme.warning : AppTheme.brandPrimary,
                foregroundColor: const Color(0xFF061508),
              ),
            )
          else if (!_descargando)
            ElevatedButton.icon(
              onPressed: _copiarEnlace,
              icon: const Icon(Icons.copy),
              label: const Text('Copiar enlace'),
              style: ElevatedButton.styleFrom(
                backgroundColor: esObligatoria ? AppTheme.warning : AppTheme.brandPrimary,
                foregroundColor: const Color(0xFF061508),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filaVersion(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
          Text(
            valor,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
