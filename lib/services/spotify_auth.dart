import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';

/// Error ya traducible: [messageKey] se pasa a tr().
class SpotifyException implements Exception {
  const SpotifyException(this.messageKey);
  final String messageKey;
}

/// Datos del perfil que devuelve GET /v1/me.
class SpotifyProfile {
  const SpotifyProfile({required this.id, required this.name, this.email = '', this.imageUrl = ''});

  final String id;
  final String name;

  /// Puede venir vacío: Spotify no siempre entrega el correo.
  final String email;
  final String imageUrl;

  factory SpotifyProfile.fromApi(Map<String, dynamic> json) {
    final images = (json['images'] as List?) ?? const [];
    final id = json['id'] as String? ?? '';
    final name = (json['display_name'] as String?)?.trim() ?? '';
    return SpotifyProfile(
      id: id,
      name: name.isEmpty ? id : name,
      email: json['email'] as String? ?? '',
      imageUrl: images.isEmpty ? '' : (images.first as Map<String, dynamic>)['url'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email, 'imageUrl': imageUrl};

  factory SpotifyProfile.fromJson(Map<String, dynamic> json) => SpotifyProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String? ?? '',
        imageUrl: json['imageUrl'] as String? ?? '',
      );
}

/// Sesión de Spotify, aparte de la de Firebase. Solo se guarda el perfil (nunca los tokens).
///
/// Una sesión de Spotify siempre es de cliente: el rol de administrador sale únicamente de
/// Firebase, y el backend solo acepta tokens de Firebase.
class SpotifySession extends ChangeNotifier {
  static const _key = 'spotify_profile';

  SpotifyProfile? profile;
  bool get active => profile != null;

  Future<void> load() async {
    final saved = (await SharedPreferences.getInstance()).getString(_key);
    if (saved == null) return;
    try {
      profile = SpotifyProfile.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } catch (_) {
      profile = null;
    }
    notifyListeners();
  }

  Future<void> start(SpotifyProfile value) async {
    profile = value;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(_key, jsonEncode(value.toJson()));
  }

  Future<void> clear() async {
    profile = null;
    notifyListeners();
    await (await SharedPreferences.getInstance()).remove(_key);
  }
}

final spotifySession = SpotifySession();

/// Abre la página de autorización y devuelve la URL de regreso (clickandtap://callback?...).
typedef SpotifyBrowser = Future<String> Function(Uri authorizeUri);

/// Inicio de sesión con Spotify: OAuth 2.0 Authorization Code con PKCE, sin Client Secret.
class SpotifyAuth {
  SpotifyAuth({String? clientId, this.client, this.browser}) : _clientId = clientId ?? spotifyClientId;

  final String _clientId;

  /// Solo para pruebas.
  final http.Client? client;
  final SpotifyBrowser? browser;

  static const scopes = 'user-read-email user-read-private';
  static const _timeout = Duration(seconds: 20);

  bool get configured => _clientId.trim().isNotEmpty;

  /// Cadena aleatoria segura con los caracteres permitidos por PKCE.
  static String randomString(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final random = Random.secure();
    return List.generate(length, (_) => chars[random.nextInt(chars.length)]).join();
  }

  /// code_challenge = base64url(SHA-256(code_verifier)) sin relleno.
  static String challengeFor(String verifier) =>
      base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');

  Uri authorizeUri({required String challenge, required String state}) =>
      Uri.https('accounts.spotify.com', '/authorize', {
        'client_id': _clientId.trim(),
        'response_type': 'code',
        'redirect_uri': spotifyRedirectUri,
        'code_challenge_method': 'S256',
        'code_challenge': challenge,
        'state': state,
        'scope': scopes,
      });

  Future<String> _openBrowser(Uri uri) {
    if (browser != null) return browser!(uri);
    if (kIsWeb) throw const SpotifyException('spotifyWeb');
    return FlutterWebAuth2.authenticate(url: uri.toString(), callbackUrlScheme: spotifyCallbackScheme);
  }

  /// Flujo completo: autorizar, cambiar el código por un token y leer el perfil.
  Future<SpotifyProfile> signIn() async {
    if (!configured) throw const SpotifyException('spotifyMissing');
    final verifier = randomString(64);
    final state = randomString(24);

    final String result;
    try {
      result = await _openBrowser(authorizeUri(challenge: challengeFor(verifier), state: state));
    } on PlatformException catch (e) {
      throw SpotifyException(e.code == 'CANCELED' ? 'spotifyCancel' : 'spotifyFail');
    }

    final back = Uri.parse(result).queryParameters;
    if (back['error'] != null) {
      throw SpotifyException(back['error'] == 'access_denied' ? 'spotifyCancel' : 'spotifyFail');
    }
    final code = back['code'];
    // El state debe ser el que se envió: descarta respuestas que no pidió esta app.
    if (code == null || back['state'] != state) throw const SpotifyException('spotifyFail');

    final token = await _request(() => (client?.post ?? http.post)(
          Uri.https('accounts.spotify.com', '/api/token'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {
            'grant_type': 'authorization_code',
            'code': code,
            'redirect_uri': spotifyRedirectUri,
            'client_id': _clientId.trim(),
            'code_verifier': verifier,
          },
        ));
    final accessToken = token['access_token'] as String?;
    if (accessToken == null) throw const SpotifyException('spotifyFail');

    final me = await _request(() => (client?.get ?? http.get)(
          Uri.https('api.spotify.com', '/v1/me'),
          headers: {'Authorization': 'Bearer $accessToken'},
        ));
    final profile = SpotifyProfile.fromApi(me);
    if (profile.id.isEmpty) throw const SpotifyException('spotifyFail');
    return profile;
  }

  Future<Map<String, dynamic>> _request(Future<http.Response> Function() send) async {
    final http.Response res;
    try {
      res = await send().timeout(_timeout);
    } catch (_) {
      throw const SpotifyException('offline');
    }
    // 403: la app está en modo de desarrollo y la cuenta no está autorizada.
    if (res.statusCode == 403) throw const SpotifyException('spotifyForbidden');
    if (res.statusCode != 200) throw const SpotifyException('spotifyFail');
    try {
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const SpotifyException('spotifyFail');
    }
  }
}
