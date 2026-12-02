import 'package:firebase_auth/firebase_auth.dart';

import 'config.dart';

/// Perspectiva de la app según la cuenta de Firebase.
enum AppRole { admin, customer }

/// La cuenta de [adminEmail] (sin importar mayúsculas) es administrador; cualquier otra
/// cuenta, incluidas las de Google, es cliente.
AppRole roleForEmail(String? email) =>
    (email ?? '').trim().toLowerCase() == adminEmail ? AppRole.admin : AppRole.customer;

AppRole roleFor(User? user) => roleForEmail(user?.email);
