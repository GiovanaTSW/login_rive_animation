import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import 'api_service.dart';

/// Sube imágenes de producto al bucket público de Supabase Storage y devuelve la URL pública.
class StorageService {
  static const maxBytes = 5 * 1024 * 1024;

  static const _mimeByExtension = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  static const _extensionByMime = {
    'image/jpeg': 'jpg',
    'image/png': 'png',
    'image/webp': 'webp',
  };

  /// Extensión válida a partir del nombre o, si no la tiene, del tipo MIME; null si no es una imagen permitida.
  static String? extensionFor(String fileName, String? mimeType) {
    final dot = fileName.lastIndexOf('.');
    final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
    if (_mimeByExtension.containsKey(ext)) return ext;
    return _extensionByMime[mimeType?.toLowerCase()];
  }

  static String _randomName(String ext) {
    final random = Random.secure();
    final suffix = List.generate(6, (_) => random.nextInt(36).toRadixString(36)).join();
    return 'p_${DateTime.now().millisecondsSinceEpoch}_$suffix.$ext';
  }

  /// URL pública de un archivo del bucket.
  static String publicUrl(String name) => '$supabaseUrl/storage/v1/object/public/$supabaseBucket/$name';

  /// POST /storage/v1/object/{bucket}/{archivo}. Falla con una clave de texto, nunca con el error crudo.
  ///
  /// [client] y [configured] existen para las pruebas, que nunca deben tocar el bucket real.
  static Future<String> uploadProductImage(Uint8List bytes, String ext,
      {http.Client? client, bool? configured}) async {
    if (!(configured ?? supabaseConfigured)) throw const ApiException('supabaseMissing');
    if (bytes.isEmpty || bytes.length > maxBytes) throw const ApiException('eImgType');

    final name = _randomName(ext);
    final http.Response res;
    try {
      res = await (client?.post ?? http.post)(
        Uri.parse('$supabaseUrl/storage/v1/object/$supabaseBucket/$name'),
        headers: {
          'apikey': supabaseAnonKey,
          'Authorization': 'Bearer $supabaseAnonKey',
          'Content-Type': _mimeByExtension[ext]!,
          'x-upsert': 'false',
        },
        body: bytes,
      ).timeout(const Duration(seconds: 40));
    } catch (_) {
      throw const ApiException('uploadFail');
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return publicUrl(name);
    throw ApiException(
      const {400, 401, 403, 404}.contains(res.statusCode) ? 'uploadDenied' : 'uploadFail',
      res.statusCode,
    );
  }
}
