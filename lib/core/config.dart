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
