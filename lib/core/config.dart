import 'package:flutter/foundation.dart';

/// Cambia la URL sin editar código:
/// flutter run --dart-define=API_URL=http://192.168.1.20:8088
const _apiFromEnv = String.fromEnvironment('API_URL');

String get apiBaseUrl {
  if (_apiFromEnv.isNotEmpty) return _apiFromEnv;
  // El emulador Android llama "10.0.2.2" a la computadora.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8088';
  }
  return 'http://localhost:8088';
}

/// Teléfono de la tienda para pedidos: código de país + número, solo dígitos.
const whatsappNumber = '529991146410';
const whatsappShown = '+52 999 114 6410';

/// La cuenta que ve el panel de administrador. Solo cambia lo que se muestra:
/// el servidor aplica la misma regla (`app.firebase.admin-emails`) y es quien protege los datos.
const adminEmail = 'giovana.diaz@tecdesoftware.edu.mx';

/// Supabase Storage (bucket público "productos"). Pega aquí tu URL y tu anon key, o pásalas al correr:
/// flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...
/// La anon key es pública por diseño, pero el bucket debe permitir INSERT para el rol "anon".
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://saiabmtohchknemeedie.supabase.co',
);
const supabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_cmfGqX6TbpSDuLXeUX7QAQ_Ww0P7c--',
);
const supabaseBucket = 'productos';

bool get supabaseConfigured =>
    supabaseUrl.startsWith('https://') &&
    !supabaseUrl.contains('TU-PROYECTO') &&
    !supabaseAnonKey.startsWith('PEGA_AQUI');

/// Asistente de compras con Gemini. La clave NO va en el código: pásala al correr con
///   flutter run --dart-define=GEMINI_API_KEY=tu_clave
/// o guárdala en `dart_defines.json` (ignorado por git) y usa --dart-define-from-file=dart_defines.json.
/// Crea la clave en https://aistudio.google.com/apikey
const geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

/// Cambia de modelo sin tocar código: --dart-define=GEMINI_MODEL=nombre-del-modelo
/// Si el modelo principal está saturado o ya no existe, se intenta una vez con [geminiFallbackModel].
const geminiModel = String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-flash-lite-latest');
const geminiFallbackModel = 'gemini-3.1-flash-lite';

/// Inicio de sesión con Spotify (OAuth 2.0 con PKCE: solo el Client ID, sin Client Secret).
///   --dart-define=SPOTIFY_CLIENT_ID=tu_client_id
/// En el panel de Spotify debe estar registrada la Redirect URI [spotifyRedirectUri].
const spotifyClientId = String.fromEnvironment('SPOTIFY_CLIENT_ID');
///
/// Plan B, solo si Spotify rechaza esa URI: --dart-define=SPOTIFY_CALLBACK_SCHEME=com.example.loginriveanimation
/// (también está declarado en AndroidManifest.xml) y registra com.example.loginriveanimation://callback.
const spotifyCallbackScheme = String.fromEnvironment('SPOTIFY_CALLBACK_SCHEME', defaultValue: 'clickandtap');
const spotifyRedirectUri = '$spotifyCallbackScheme://callback';
