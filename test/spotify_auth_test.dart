import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_rive_animation/core/config.dart';
import 'package:login_rive_animation/core/session.dart';
import 'package:login_rive_animation/services/spotify_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const json = {'content-type': 'application/json; charset=utf-8'};

  /// Navegador falso: regresa con un código y el mismo state, salvo que se indique otra cosa.
  SpotifyBrowser browser({String? query, void Function(Uri)? onOpen}) => (uri) async {
        onOpen?.call(uri);
        return '$spotifyRedirectUri?${query ?? 'code=abc&state=${Uri.encodeQueryComponent(uri.queryParameters['state']!)}'}';
      };

  MockClient api({int meStatus = 200, List<http.Request>? log}) => MockClient((request) async {
        log?.add(request);
        if (request.url.path == '/api/token') return http.Response('{"access_token":"tok"}', 200, headers: json);
        return http.Response(
          jsonEncode({
            'id': 'alex123',
            'display_name': 'Alex Ejemplo',
            'email': 'alex@example.com',
            'images': [
              {'url': 'https://img.example/a.png'}
            ],
          }),
          meStatus,
          headers: json,
        );
      });

  Future<String> keyFor(SpotifyAuth auth) async {
    try {
      await auth.signIn();
    } on SpotifyException catch (e) {
      return e.messageKey;
    }
    return 'sin error';
  }

  test('el code_challenge cumple el ejemplo del estándar PKCE (RFC 7636)', () {
    expect(SpotifyAuth.challengeFor('dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk'),
        'E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM');
    final verifier = SpotifyAuth.randomString(64);
    expect(verifier, matches(RegExp(r'^[A-Za-z0-9\-._~]{64}$')));
    expect(SpotifyAuth.randomString(64), isNot(verifier));
  });

  test('flujo completo: autoriza con PKCE, cambia el código sin secreto y lee el perfil', () async {
    late Uri authorize;
    final log = <http.Request>[];
    final auth = SpotifyAuth(clientId: 'cliente', client: api(log: log), browser: browser(onOpen: (u) => authorize = u));

    final profile = await auth.signIn();

    expect([profile.id, profile.name, profile.email, profile.imageUrl],
        ['alex123', 'Alex Ejemplo', 'alex@example.com', 'https://img.example/a.png']);
    expect(authorize.host, 'accounts.spotify.com');
    expect(authorize.queryParameters['redirect_uri'], 'clickandtap://callback');
    expect(authorize.queryParameters['code_challenge_method'], 'S256');
    expect(authorize.queryParameters['scope'], 'user-read-email user-read-private');

    final token = log.first.bodyFields;
    expect(SpotifyAuth.challengeFor(token['code_verifier']!), authorize.queryParameters['code_challenge']);
    expect(token, isNot(contains('client_secret')));
    expect(log.last.headers['Authorization'], 'Bearer tok');
  });

  test('cancelar, un state ajeno, sin Client ID o una cuenta no autorizada dan mensajes claros', () async {
    expect(await keyFor(SpotifyAuth(clientId: '', client: api(), browser: browser())), 'spotifyMissing');
    expect(await keyFor(SpotifyAuth(clientId: 'c', client: api(), browser: (_) async => throw PlatformException(code: 'CANCELED'))),
        'spotifyCancel');
    expect(await keyFor(SpotifyAuth(clientId: 'c', client: api(), browser: browser(query: 'error=access_denied'))),
        'spotifyCancel');
    expect(await keyFor(SpotifyAuth(clientId: 'c', client: api(), browser: browser(query: 'code=abc&state=otro'))),
        'spotifyFail');
    expect(await keyFor(SpotifyAuth(clientId: 'c', client: api(meStatus: 403), browser: browser())), 'spotifyForbidden');
    expect(
        await keyFor(SpotifyAuth(
            clientId: 'c', client: MockClient((_) async => throw http.ClientException('x')), browser: browser())),
        'offline');
  });

  test('la sesión se guarda, se restaura y se borra', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SpotifySession();
    await first.start(const SpotifyProfile(id: 'a', name: 'Alex'));

    final restored = SpotifySession();
    await restored.load();
    expect(restored.active, isTrue);
    expect(restored.profile!.name, 'Alex');

    await restored.clear();
    final empty = SpotifySession();
    await empty.load();
    expect(empty.active, isFalse);
  });

  test('sin usuario de Firebase (sesión de Spotify) el rol siempre es cliente', () {
    expect(roleFor(null), AppRole.customer);
  });
}
