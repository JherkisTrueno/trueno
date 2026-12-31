import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:trueno_mobile/core/network/api_client.dart';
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

  /// Comprime una imagen a máximo 800px de ancho, calidad 80%.
  Future<List<int>> comprimir(XFile archivo) async {
    final bytes = await archivo.readAsBytes();
    final imagen = img.decodeImage(bytes);
    if (imagen == null) return bytes;
    final redimensionada = img.copyResize(imagen, width: 800);
    return img.encodeJpg(redimensionada, quality: 80);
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
