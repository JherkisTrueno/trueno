import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trueno_mobile/core/services/update_service.dart';
import 'package:trueno_mobile/core/theme/app_theme.dart';

/// Diálogo que muestra al usuario que hay una actualización disponible.
///
/// - Si es **obligatoria**: muestra botón de descarga y no se puede cerrar
///   sin actualizar (bloqueante).
/// - Si es **opcional**: muestra botón de descarga y opción de "Más tarde".
class UpdateDialog {
  UpdateDialog._();

  /// Muestra el diálogo de actualización.
  ///
  /// Retorna `true` si el usuario decidió descargar/actualizar,
  /// `false` si decidió posponer (solo posible si no es obligatoria).
  static Future<bool> mostrar(
    BuildContext context,
    UpdateCheckResult resultado,
  ) async {
    if (!resultado.hayActualizacion) return false;

    final esObligatoria = resultado.obligatoria;

    return await showDialog<bool>(
          context: context,
          barrierDismissible: !esObligatoria,
          builder: (ctx) => PopScope(
            canPop: !esObligatoria,
            child: AlertDialog(
              backgroundColor: AppTheme.surfaceElevated,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: [
                  Icon(
                    esObligatoria ? Icons.system_update_alt : Icons.update,
                    color: esObligatoria ? Colors.orange : AppTheme.brandPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    esObligatoria ? 'Actualización Requerida' : 'Actualización Disponible',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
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
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  _buildFilaVersion('Versión actual', resultado.versionActual),
                  if (resultado.versionNueva != null)
                    _buildFilaVersion('Versión disponible', resultado.versionNueva!),
                  if (resultado.versionMinima != null)
                    _buildFilaVersion('Versión mínima', resultado.versionMinima!),
                  if (resultado.urlDescarga != null && resultado.urlDescarga!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SelectableText(
                      resultado.urlDescarga!,
                      style: const TextStyle(color: AppTheme.info, fontSize: 11),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Copia el enlace, ábrelo en tu navegador, descarga el APK y reinstala la app.',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ],
              ),
              actions: [
                if (!esObligatoria)
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Más tarde', style: TextStyle(color: Colors.grey)),
                  ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final url = resultado.urlDescarga ??
                        'https://github.com/JherkisTrueno/trueno/releases/latest';
                    await Clipboard.setData(ClipboardData(text: url));
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Enlace copiado. Ábrelo en tu navegador para descargar el APK.'),
                          backgroundColor: AppTheme.success,
                        ),
                      );
                    }
                    if (!esObligatoria && ctx.mounted) {
                      Navigator.pop(ctx, true);
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Copiar enlace'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: esObligatoria ? AppTheme.warning : AppTheme.brandPrimary,
                    foregroundColor: const Color(0xFF061508),
                  ),
                ),
              ],
            ),
          ),
        ) ??
        false;
  }

  static Widget _buildFilaVersion(String label, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[400], fontSize: 13)),
          Text(valor, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
