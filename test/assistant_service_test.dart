import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_rive_animation/models/product.dart';
import 'package:login_rive_animation/services/api_service.dart';
import 'package:login_rive_animation/services/assistant_service.dart';

void main() {
  Product product(int id, String name, double price, int stock,
          {String type = 'KEYCHAIN', String description = '', String material = '', String variant = ''}) =>
      Product.fromJson({
        'id': id,
        'name': name,
        'type': type,
        'price': price,
        'stock': stock,
        'description': description,
        'material': material,
        'variant': variant,
      });

  final catalog = [
    product(1, 'Llavero NFC', 99.5, 50, description: 'Llavero con chip NFC.', material: 'Acrílico'),
    product(2, 'Placa NFC', 249, 80, type: 'PLATE'),
    product(3, 'Sticker QR', 39, 0, type: 'STICKER'),
  ];

  String replyJson(String text) => jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': text}
              ]
            }
          }
        ]
      });

  test('el contexto lista solo productos reales, con disponibilidad y sin inventar datos', () {
    final context = AssistantService.catalogContext(catalog);
    final lines = context.split('\n');

    expect(lines, hasLength(3));
    expect(lines[0], contains('[1] Llavero NFC'));
    expect(lines[0], contains('categoría: Llaveros'));
    expect(lines[0], contains('precio: \$99.50 MXN'));
    expect(lines[0], contains('disponibilidad: en stock'));
    expect(lines[0], contains('material: Acrílico'));
    expect(lines[1], contains('categoría: Placas'));
    expect(lines[1], contains('disponibilidad: en stock'));
    expect(lines[2], contains('disponibilidad: agotado'));
    expect(lines[1], isNot(contains('material:')));
    expect(AssistantService.catalogContext(const []), contains('vacío'));
  });

  test('el poco stock se marca cuando quedan menos de 50', () {
    final low = AssistantService.catalogContext([product(9, 'Tag', 10, 49, type: 'NFC_TAG')]);
    expect(low, contains('disponibilidad: poco stock'));
  });

  test('el prompt pide español, prohíbe inventar y trae el catálogo', () {
    final prompt = AssistantService.systemPrompt(catalog);
    expect(prompt, contains('español'));
    expect(prompt, contains('Nunca inventes'));
    expect(prompt, contains('no está en el catálogo'));
    expect(prompt, contains('CATÁLOGO ACTUAL'));
    expect(prompt, contains('Sticker QR'));
    expect(AssistantService.systemPrompt(catalog, lang: 'en'), contains('English'));
  });

  test('el historial empieza con el usuario, une turnos repetidos y omite errores', () {
    final contents = AssistantService.buildContents([
      const ChatMessage.assistant('mensaje suelto'),
      const ChatMessage.user('hola'),
      const ChatMessage.error('aiOffline'),
      const ChatMessage.user('¿sigues ahí?'),
      const ChatMessage.assistant('sí'),
      const ChatMessage.user('precio del llavero'),
    ]);

    expect(contents.map((c) => c['role']), ['user', 'model', 'user']);
    expect((contents.first['parts'] as List).map((p) => p['text']), ['hola', '¿sigues ahí?']);
  });

  test('solo se mandan los últimos mensajes', () {
    final many = [for (var i = 0; i < 30; i++) ChatMessage.user('pregunta $i')];
    final contents = AssistantService.buildContents(many);
    expect((contents.single['parts'] as List), hasLength(AssistantService.historyLimit));
    expect((contents.single['parts'] as List).last['text'], 'pregunta 29');
  });

  test('la petición lleva el catálogo, la pregunta y la clave en un encabezado (no en la URL)', () async {
    late http.Request sent;
    final service = AssistantService(
      apiKey: 'clave-de-prueba',
      model: 'modelo-x',
      client: MockClient((request) async {
        sent = request;
        return http.Response(replyJson('El más barato es **Sticker QR** (\$39.00).'), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

    final reply = await service.ask(history: [const ChatMessage.user('¿Cuál es el más barato?')], catalog: catalog);

    expect(reply, contains('Sticker QR'));
    expect(sent.method, 'POST');
    expect(sent.url.host, 'generativelanguage.googleapis.com');
    expect(sent.url.path, endsWith('/models/modelo-x:generateContent'));
    expect(sent.url.toString(), isNot(contains('clave-de-prueba')));
    expect(sent.headers['x-goog-api-key'], 'clave-de-prueba');

    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    final system = (body['systemInstruction']['parts'] as List).single['text'] as String;
    expect(system, contains('Llavero NFC'));
    expect(system, contains('\$249.00 MXN'));
    expect((body['contents'] as List).single['parts'][0]['text'], '¿Cuál es el más barato?');
  });

  test('sin clave no se llama a la red', () async {
    final service = AssistantService(
      apiKey: '',
      client: MockClient((_) async => throw StateError('no debe llamar a la red')),
    );
    await expectLater(
      service.ask(history: [const ChatMessage.user('hola')], catalog: catalog),
      throwsA(isA<ApiException>().having((e) => e.messageKey, 'clave', 'aiMissingKey')),
    );
  });

  test('si el modelo principal está saturado se usa una vez el de respaldo', () async {
    final models = <String>[];
    final service = AssistantService(
      apiKey: 'k',
      model: 'principal',
      client: MockClient((request) async {
        models.add(request.url.pathSegments.last.split(':').first);
        return models.length == 1
            ? http.Response('', 503)
            : http.Response(replyJson('listo'), 200, headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );

    expect(await service.ask(history: [const ChatMessage.user('hola')], catalog: catalog), 'listo');
    expect(models, hasLength(2));
    expect(models.first, 'principal');
  });

  test('los errores del servicio se convierten en mensajes amables', () async {
    Future<String> keyFor(http.Response Function() response) async {
      final service = AssistantService(apiKey: 'k', client: MockClient((_) async => response()));
      try {
        await service.ask(history: [const ChatMessage.user('hola')], catalog: catalog);
      } on ApiException catch (e) {
        return e.messageKey;
      }
      return 'sin error';
    }

    expect(await keyFor(() => http.Response('', 429)), 'aiBusy');
    expect(await keyFor(() => http.Response('', 403)), 'aiKey');
    expect(await keyFor(() => http.Response('{"error":{"message":"API key not valid."}}', 400)), 'aiKey');
    expect(await keyFor(() => http.Response('', 404)), 'aiModel');
    expect(await keyFor(() => http.Response('', 500)), 'aiFail');
    expect(await keyFor(() => http.Response('', 503)), 'aiBusy');
    expect(await keyFor(() => http.Response('{"candidates":[]}', 200)), 'aiFail');
    expect(await keyFor(() => throw http.ClientException('Failed to fetch')), 'aiOffline');
  });
}
