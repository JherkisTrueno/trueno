import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Resultado de la verificación de actualización.
class UpdateCheckResult {
  final bool hayActualizacion;
  final bool obligatoria;
  final String versionActual;
  final String? versionMinima;
  final String? versionNueva;
  final String? urlDescarga;
  final String? mensaje;

  UpdateCheckResult({
    required this.hayActualizacion,
    required this.obligatoria,
    required this.versionActual,
    this.versionMinima,
    this.versionNueva,
    this.urlDescarga,
    this.mensaje,
  });

  factory UpdateCheckResult.sinActualizacion(String versionActual) {
    return UpdateCheckResult(
      hayActualizacion: false,
      obligatoria: false,
      versionActual: versionActual,
    );
  }

  factory UpdateCheckResult.error(String mensaje) {
    return UpdateCheckResult(
      hayActualizacion: false,
      obligatoria: false,
      versionActual: 'desconocida',
      mensaje: mensaje,
    );
  }
}

/// Servicio de auto-actualización.
///
/// Consulta `GET /configuracion/version-app` al iniciar la app y compara
/// la versión instalada (via package_info_plus) con la versión del backend.
///
/// Endpoint esperado en el backend:
/// ```json
/// {
///   "version_minima": "1.1.0",
///   "version_actual": "1.2.0",
///   "url_descarga": "https://.../app-release.apk",
///   "actualizacion_obligatoria": false
/// }
/// ```
class UpdateService {
  final Dio _dio = GetIt.instance<Dio>();

  /// Obtiene la versión instalada de la app.
  Future<String> obtenerVersionInstalada() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.version;
  }

  /// Compara versiones semánticas (ej: "1.2.0" vs "1.10.0").
  /// Retorna:
  ///   -1 si [a] < [b]
  ///    0 si [a] == [b]
  ///    1 si [a] > [b]
  static int compararVersiones(String a, String b) {
    final partesA = a.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    final partesB = b.split('.').map((p) => int.tryParse(p) ?? 0).toList();

    final longitud = partesA.length > partesB.length ? partesA.length : partesB.length;

    for (var i = 0; i < longitud; i++) {
      final numA = i < partesA.length ? partesA[i] : 0;
      final numB = i < partesB.length ? partesB[i] : 0;
      if (numA < numB) return -1;
      if (numA > numB) return 1;
    }
    return 0;
  }

  /// Verifica si hay una actualización disponible.
  Future<UpdateCheckResult> verificarActualizacion() async {
    try {
      final versionInstalada = await obtenerVersionInstalada();

      final response = await _dio.get('/app/version');
      final data = response.data as Map<String, dynamic>;

      final versionMinima = data['version_minima'] as String?;
      final versionNueva = data['version_actual'] as String?;
      final urlDescarga = data['url_descarga'] as String?;
      final obligatoria = data['actualizacion_obligatoria'] as bool? ?? false;

      if (versionNueva == null) {
        return UpdateCheckResult.sinActualizacion(versionInstalada);
      }

      // Si la versión instalada es menor que la disponible, hay actualización
      final esMenor = compararVersiones(versionInstalada, versionNueva) < 0;

      // Si hay versión mínima y la instalada es menor, es obligatoria
      final esMenorQueMinima = versionMinima != null &&
          compararVersiones(versionInstalada, versionMinima) < 0;

      return UpdateCheckResult(
        hayActualizacion: esMenor,
        obligatoria: obligatoria || esMenorQueMinima,
        versionActual: versionInstalada,
        versionMinima: versionMinima,
        versionNueva: versionNueva,
        urlDescarga: urlDescarga,
      );
    } catch (e) {
      // Si el endpoint no existe o falla, no bloqueamos la app
      return UpdateCheckResult.error('No se pudo verificar actualizaciones: ${e.toString()}');
    }
  }

  /// Descarga un APK directo al directorio temporal y abre el instalador nativo de Android.
  /// Retorna null si abrió el instalador sin error, o un mensaje de error en caso contrario.
  Future<String?> descargarEInstalarApk(
    String url, {
    void Function(double progreso)? onProgress,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final destino = '${dir.path}/trueno_update.apk';

      // Usa un Dio limpio sin Authorization header para descargas públicas (GitHub Releases / R2)
      final downloader = Dio(
        BaseOptions(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 5),
        ),
      );
      await downloader.download(
        url,
        destino,
        onReceiveProgress: (received, total) {
          if (total > 0 && onProgress != null) {
            onProgress(received / total);
          }
        },
      );

      final result = await OpenFilex.open(
        destino,
        type: 'application/vnd.android.package-archive',
      );
      if (result.type != ResultType.done) {
        return result.message;
      }
      return null;
    } catch (e) {
      return 'No se pudo descargar el APK: $e';
    }
  }
}
