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
class _ReleaseGitHub {
  final String version;
  final String apkUrl;
  const _ReleaseGitHub({required this.version, required this.apkUrl});
}

class UpdateService {
  final Dio _dio = GetIt.instance<Dio>();

  static const String _repo = 'JherkisTrueno/trueno';
  static const String _apkAsset = 'app-arm64-v8a-release.apk';

  static String _normalizarVersion(String tag) {
    final limpio = tag.trim();
    if (limpio.toLowerCase().startsWith('v')) return limpio.substring(1);
    return limpio;
  }

  /// Consulta GitHub directamente para detectar la última release publicada.
  /// Así la detección no depende de que el backend pueda consultar GitHub.
  Future<_ReleaseGitHub?> _ultimaReleaseGitHub() async {
    final client = Dio(
      BaseOptions(
        followRedirects: false,
        validateStatus: (status) => status != null && status < 400,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {'User-Agent': 'trueno-mobile'},
      ),
    );

    // 1) Redirect de github.com/releases/latest (sin límite de tasa de la API)
    try {
      final resp = await client.get<dynamic>(
        'https://github.com/$_repo/releases/latest',
      );
      final location = resp.headers.value('location') ?? '';
      const marker = '/releases/tag/';
      if (location.contains(marker)) {
        final tag = location
            .split(marker)[1]
            .split('/')
            .first
            .split('?')
            .first;
        final version = _normalizarVersion(tag);
        if (version.isNotEmpty) {
          return _ReleaseGitHub(
            version: version,
            apkUrl: 'https://github.com/$_repo/releases/download/$tag/$_apkAsset',
          );
        }
      }
    } catch (_) {
      // Continúa con la API como respaldo
    }

    // 2) Respaldo: API pública de releases de GitHub
    try {
      final resp = await client.get<Map<String, dynamic>>(
        'https://api.github.com/repos/$_repo/releases/latest',
      );
      final data = resp.data;
      final tag = (data?['tag_name'] as String?) ?? '';
      final version = _normalizarVersion(tag);
      if (version.isEmpty) return null;
      var apkUrl =
          'https://github.com/$_repo/releases/download/$tag/$_apkAsset';
      final assets = (data?['assets'] as List<dynamic>?) ?? const [];
      for (final a in assets) {
        final asset = a as Map<String, dynamic>;
        final url = asset['browser_download_url'];
        if (asset['name'] == _apkAsset && url is String) {
          apkUrl = url;
          break;
        }
      }
      return _ReleaseGitHub(version: version, apkUrl: apkUrl);
    } catch (_) {
      return null;
    }
  }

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
  ///
  /// Toma la versión más reciente entre el backend (`/app/version`) y la
  /// última release publicada en GitHub, de modo que una release nueva se
  /// detecta aunque el backend reporte una versión desactualizada.
  Future<UpdateCheckResult> verificarActualizacion() async {
    try {
      final versionInstalada = await obtenerVersionInstalada();

      Map<String, dynamic>? backend;
      try {
        final response = await _dio.get('/app/version');
        backend = response.data as Map<String, dynamic>;
      } catch (_) {
        backend = null;
      }

      final release = await _ultimaReleaseGitHub();

      var versionNueva = (backend?['version_actual'] as String?)?.trim();
      var urlDescarga = (backend?['url_descarga'] as String?)?.trim();
      final versionMinima = backend?['version_minima'] as String?;
      final obligatoriaBackend =
          backend?['actualizacion_obligatoria'] as bool? ?? false;

      if (release != null) {
        if (versionNueva == null || versionNueva.isEmpty) {
          versionNueva = release.version;
          urlDescarga = release.apkUrl;
        } else if (compararVersiones(release.version, versionNueva) > 0) {
          // GitHub tiene una release más nueva que la reportada por el backend
          versionNueva = release.version;
          urlDescarga = release.apkUrl;
        } else if (urlDescarga == null ||
            urlDescarga.isEmpty ||
            !urlDescarga.toLowerCase().contains('.apk')) {
          urlDescarga = release.apkUrl;
        }
      }

      if (versionNueva == null || versionNueva.isEmpty) {
        return UpdateCheckResult.error(
          'No se pudo verificar actualizaciones (sin conexión).',
        );
      }

      // Si la versión instalada es menor que la disponible, hay actualización
      final esMenor = compararVersiones(versionInstalada, versionNueva) < 0;

      // Si hay versión mínima y la instalada es menor, es obligatoria
      final esMenorQueMinima = versionMinima != null &&
          versionMinima.isNotEmpty &&
          compararVersiones(versionInstalada, versionMinima) < 0;

      return UpdateCheckResult(
        hayActualizacion: esMenor,
        obligatoria: obligatoriaBackend || esMenorQueMinima,
        versionActual: versionInstalada,
        versionMinima: versionMinima,
        versionNueva: versionNueva,
        urlDescarga: urlDescarga,
      );
    } catch (e) {
      // Si falla todo, no bloqueamos la app
      return UpdateCheckResult.error(
        'No se pudo verificar actualizaciones: ${e.toString()}',
      );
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
