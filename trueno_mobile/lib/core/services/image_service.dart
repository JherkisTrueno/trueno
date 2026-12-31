import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:get_it/get_it.dart';

class ImageService {
  final Dio _dio = GetIt.instance<Dio>();
  final ImagePicker _picker = ImagePicker();

  /// Abre la cámara para tomar una foto.
  Future<XFile?> tomarFoto() async {
    return await _picker.pickImage(source: ImageSource.camera, imageQuality: 80, maxWidth: 1600);
  }

  /// Abre la galería para elegir una foto.
  Future<XFile?> elegirDeGaleria() async {
    return await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
  }

  /// Optimiza imágenes grandes para catálogo (máx 1600px, calidad 88) sin reescalar fotos pequeñas.
  Future<List<int>> comprimir(XFile archivo) async {
    final bytes = await archivo.readAsBytes();
    final imagen = img.decodeImage(bytes);
    if (imagen == null) return bytes;
    const maxDim = 1600;
    final needsResize = imagen.width > maxDim || imagen.height > maxDim;
    if (!needsResize && bytes.length <= 450 * 1024) return bytes;
    final procesada = needsResize
        ? (imagen.width >= imagen.height
            ? img.copyResize(imagen, width: maxDim)
            : img.copyResize(imagen, height: maxDim))
        : imagen;
    final jpg = img.encodeJpg(procesada, quality: 88);
    return jpg.length < bytes.length ? jpg : bytes;
  }

  /// Sube una imagen al backend y retorna la URL pública.
  Future<String> subirImagen(XFile archivo) async {
    final comprimida = await comprimir(archivo);
    final formData = FormData.fromMap({
      'archivo': MultipartFile.fromBytes(comprimida, filename: 'producto.jpg'),
    });
    final res = await _dio.post('/productos/upload-imagen', data: formData);
    return res.data['url'] as String;
  }
}
