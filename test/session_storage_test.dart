import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_rive_animation/core/config.dart';
import 'package:login_rive_animation/core/session.dart';
import 'package:login_rive_animation/services/api_service.dart';
import 'package:login_rive_animation/services/storage_service.dart';

void main() {
  test('el rol sale del correo, sin importar mayúsculas ni espacios', () {
    expect(roleForEmail('giovana.diaz@tecdesoftware.edu.mx'), AppRole.admin);
    expect(roleForEmail('  Giovana.Diaz@TecDeSoftware.edu.mx '), AppRole.admin);
    expect(roleForEmail('test@tecdesoftware.edu.mx'), AppRole.customer);
    expect(roleForEmail('otra.persona@gmail.com'), AppRole.customer);
    expect(roleForEmail(null), AppRole.customer);
  });

  test('solo se aceptan imágenes JPG, PNG o WebP', () {
    expect(StorageService.extensionFor('foto.JPG', null), 'jpg');
    expect(StorageService.extensionFor('foto.webp', 'image/webp'), 'webp');
    expect(StorageService.extensionFor('sin_extension', 'image/png'), 'png');
    expect(StorageService.extensionFor('doc.pdf', 'application/pdf'), isNull);
    expect(StorageService.extensionFor('script.svg', null), isNull);
  });

  // Sin red: se usa un cliente falso para que ninguna prueba suba archivos al bucket real.
  test('sin configurar Supabase no se intenta subir nada', () async {
    final client = MockClient((_) async => throw StateError('no debe llamar a la red'));
    await expectLater(
      StorageService.uploadProductImage(Uint8List.fromList([1, 2, 3]), 'png', client: client, configured: false),
      throwsA(isA<ApiException>().having((e) => e.messageKey, 'clave', 'supabaseMissing')),
    );
  });

  test('la subida manda la imagen al bucket y devuelve su URL pública', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{"Key":"productos/x.png"}', 200);
    });
    final url = await StorageService.uploadProductImage(Uint8List.fromList([1, 2, 3]), 'png',
        client: client, configured: true);

    expect(sent.method, 'POST');
    expect(sent.url.path, startsWith('/storage/v1/object/$supabaseBucket/'));
    expect(sent.headers['Content-Type'], 'image/png');
    expect(sent.headers['x-upsert'], 'false');
    expect(sent.bodyBytes, [1, 2, 3]);
    expect(url, startsWith('$supabaseUrl/storage/v1/object/public/$supabaseBucket/'));
    expect(url, endsWith('.png'));
  });

  test('si Supabase rechaza o falla se avisa con claves de texto', () async {
    Future<Object?> upload(int status) => StorageService.uploadProductImage(Uint8List.fromList([1]), 'jpg',
            client: MockClient((_) async => http.Response('', status)), configured: true)
        .then<Object?>((v) => v, onError: (Object e) => (e as ApiException).messageKey);

    expect(await upload(403), 'uploadDenied');
    expect(await upload(404), 'uploadDenied');
    expect(await upload(500), 'uploadFail');
  });
}
