import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/app_state.dart';
import 'firebase_options.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'services/spotify_auth.dart';
import 'theme/ct_theme.dart';

Future<void> main() async {
  // Encender el puente nativo antes de usar Firebase
  WidgetsFlutterBinding.ensureInitialized();

  // Android usa android/app/google-services.json (la app registrada con SHA-1 para Google Sign-In).
  // Pasarle ahí las opciones web causa [core/duplicate-app] y la app no arranca.
  // Web y las demás plataformas usan firebase_options.dart.
  final nativeConfig = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  await Firebase.initializeApp(options: nativeConfig ? null : firebaseOptions);
  await appState.load();
  await spotifySession.load();

  // Esperar a que Firebase restaure la sesión guardada (importante en web).
  final user = await FirebaseAuth.instance.authStateChanges().first;

  runApp(MyApp(signedIn: user != null || spotifySession.active));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.signedIn});

  final bool signedIn;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  String _lang = appState.lang;

  @override
  void initState() {
    super.initState();
    appState.addListener(_onChange);
  }

  @override
  void dispose() {
    appState.removeListener(_onChange);
    super.dispose();
  }

  /// tr() no depende del context: al cambiar de idioma se redibuja todo el árbol.
  void _onChange() {
    if (_lang == appState.lang) return;
    _lang = appState.lang;
    void rebuild(Element element) {
      element.markNeedsBuild();
      element.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    final home = widget.signedIn ? const HomeShell() : const WelcomeScreen();
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Click & Tap',
        theme: ctTheme(Brightness.light),
        darkTheme: ctTheme(Brightness.dark),
        themeMode: appState.themeMode,
        locale: Locale(appState.lang),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
      ),
    );
  }
}
