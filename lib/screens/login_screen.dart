import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../services/spotify_auth.dart';
import '../widgets/spotify_icon.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';
import 'forgot_password_screen.dart';
import 'home_shell.dart';
import 'sign_up_screen.dart';

/// Inicio de sesión. Sin flecha de regreso y, por OWASP, sin errores por campo:
/// solo "Credenciales inválidas".
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  final _tapi = TapiController();
  bool _obscure = true;
  bool _loading = false;
  bool _spotifyBusy = false;

  @override
  void initState() {
    super.initState();
    // Tapi mira el correo mientras se escribe y se tapa los ojos con la contraseña.
    _tapi.addListener(() {
      if (mounted) setState(() {}); // el texto del botón cambia cuando Tapi celebra
    });
    _emailFocus.addListener(() => _tapi.onEmailFocus(_emailFocus.hasFocus));
    _passFocus.addListener(() => _tapi.onPasswordFocus(_passFocus.hasFocus));
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _tapi.dispose();
    super.dispose();
  }

  void _fail(String messageKey) {
    setState(() => _loading = false);
    _tapi.fail();
    showMessage(context, tr(messageKey), error: true);
  }

  Future<void> _succeed() async {
    _tapi.success();
    // Dejar que Tapi celebre antes de entrar al catálogo.
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const HomeShell()),
      (_) => false,
    );
  }

  Future<void> _signIn(Future<UserCredential> Function() action, {bool google = false}) async {
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    _tapi.reset();
    try {
      await action();
      await spotifySession.clear(); // una sola sesión a la vez
      if (!mounted) return;
      await _succeed();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'popup-closed-by-user' || e.code == 'web-context-canceled') {
        setState(() => _loading = false);
        return;
      }
      _fail(switch (e.code) {
        'network-request-failed' => 'offline',
        'too-many-requests' => 'tooMany',
        _ => google ? 'googleFail' : 'invalid',
      });
    } catch (_) {
      if (mounted) _fail(google ? 'googleFail' : 'invalid');
    }
  }

  void _onLogin() {
    if (_loading) return;
    final email = _email.text.trim();
    if (email.isEmpty || _pass.text.isEmpty) {
      _fail('invalid');
      return;
    }
    _signIn(() => FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: _pass.text));
  }

  void _onGoogle() {
    if (_loading) return;
    final provider = GoogleAuthProvider();
    _signIn(
      () => kIsWeb
          ? FirebaseAuth.instance.signInWithPopup(provider)
          : FirebaseAuth.instance.signInWithProvider(provider),
      google: true,
    );
  }

  /// Spotify con PKCE, sin pasar por Firebase.
  Future<void> _onSpotify() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _spotifyBusy = true;
    });
    _tapi.reset();
    try {
      final profile = await SpotifyAuth().signIn();
      // Una sola sesión a la vez: si había una de Firebase (por ejemplo la de administrador), se cierra.
      await FirebaseAuth.instance.signOut();
      await spotifySession.start(profile);
      if (!mounted) return;
      await _succeed();
    } on SpotifyException catch (e) {
      if (mounted) _fail(e.messageKey);
    } catch (_) {
      if (mounted) _fail('spotifyFail');
    } finally {
      if (mounted && _tapi.mood != TapiMood.ok) setState(() => _spotifyBusy = false);
    }
  }

  void _open(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: Tapi(controller: _tapi, prop: 'key', size: 170)),
                    Text(tr('signIn'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _email,
                      focusNode: _emailFocus,
                      onChanged: _tapi.onEmailChanged,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(hintText: tr('email'), prefixIcon: const Icon(Icons.email_outlined)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pass,
                      focusNode: _passFocus,
                      obscureText: _obscure,
                      onSubmitted: (_) => _onLogin(),
                      decoration: InputDecoration(
                        hintText: tr('password'),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: tr(_obscure ? 'show' : 'hide'),
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => _open(ForgotPasswordScreen(initialEmail: _email.text.trim())),
                        child: Text(tr('forgot')),
                      ),
                    ),
                    FilledButton(
                      onPressed: _onLogin,
                      child: _loading && !_spotifyBusy && _tapi.mood != TapiMood.ok
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                            )
                          : Text(tr(_tapi.mood == TapiMood.ok ? 'welcomeBack' : 'signIn')),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(tr('or'), textAlign: TextAlign.center),
                    ),
                    OutlinedButton.icon(
                      onPressed: _onGoogle,
                      icon: const Text('G', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      label: Text(tr('google')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _onSpotify,
                      icon: _spotifyBusy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF1DB954)),
                            )
                          : const SpotifyIcon(),
                      label: Text(tr('spotify')),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(tr('noAccount')),
                        TextButton(onPressed: () => _open(const SignUpScreen()), child: Text(tr('create'))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
