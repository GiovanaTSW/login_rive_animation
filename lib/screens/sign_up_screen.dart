import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../theme/ct_theme.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';

/// Registro institucional. Sigue la pantalla `signup` del diseño aprobado:
/// encabezado en curva, idioma dentro del formulario, validación en vivo y un
/// botón que solo se activa cuando todo es válido.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

enum _Feedback { none, ok, bad }

class _SignUpScreenState extends State<SignUpScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final _emailFocus = FocusNode();
  final _passFocus = FocusNode();
  final _confirmFocus = FocusNode();
  final _tapi = TapiController();
  bool _loading = false;

  static final _domain = RegExp(r'^[^\s@]+@tecdesoftware\.edu\.mx$', caseSensitive: false);

  // ---------- estado derivado (se recalcula en cada cambio) ----------

  _Feedback get _emailState {
    final e = _email.text.trim();
    if (e.isEmpty) return _Feedback.none;
    return _domain.hasMatch(e) ? _Feedback.ok : _Feedback.bad;
  }

  /// Las 5 reglas de la contraseña: clave de texto y si se cumple.
  List<(String, bool)> get _rules {
    final p = _pass.text;
    return [
      ('rLen', p.length >= 8),
      ('rUpper', RegExp(r'[A-Z]').hasMatch(p)),
      ('rLower', RegExp(r'[a-z]').hasMatch(p)),
      ('rDigit', RegExp(r'\d').hasMatch(p)),
      ('rSymbol', RegExp(r'[^A-Za-z0-9]').hasMatch(p)),
    ];
  }

  bool get _matches => _confirm.text.isNotEmpty && _confirm.text == _pass.text;

  bool get _valid => _emailState == _Feedback.ok && _rules.every((r) => r.$2) && _matches;

  @override
  void initState() {
    super.initState();
    // Tapi mira el correo mientras se escribe y se tapa los ojos con cualquiera de las contraseñas.
    _emailFocus.addListener(() => _tapi.onEmailFocus(_emailFocus.hasFocus));
    void passwordFocus() => _tapi.onPasswordFocus(_passFocus.hasFocus || _confirmFocus.hasFocus);
    _passFocus.addListener(passwordFocus);
    _confirmFocus.addListener(passwordFocus);
  }

  // ---------- registro con Firebase (sin cambios de lógica) ----------

  Future<void> _submit() async {
    if (!_valid || _loading) return;
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim().toLowerCase(),
        password: _pass.text,
      );
      // createUser inicia sesión automáticamente: cerrarla y volver al login.
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      _tapi.success();
      await Future.delayed(const Duration(milliseconds: 1100));
      if (!mounted) return;
      showMessage(context, tr('created'));
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        _tapi.fail();
        showMessage(
          context,
          tr(switch (e.code) {
            'email-already-in-use' => 'emailUsed',
            'network-request-failed' => 'offline',
            _ => 'createFail',
          }),
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    _emailFocus.dispose();
    _passFocus.dispose();
    _confirmFocus.dispose();
    _tapi.dispose();
    super.dispose();
  }

  // ---------- piezas ----------

  Widget _input(
    TextEditingController controller,
    String hint, {
    required FocusNode focus,
    bool secret = false,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onSubmit,
  }) => TextField(
    controller: controller,
    focusNode: focus,
    obscureText: secret,
    enableSuggestions: !secret,
    autocorrect: false,
    keyboardType: secret ? TextInputType.visiblePassword : TextInputType.emailAddress,
    textInputAction: action,
    onChanged: (value) {
      if (!secret) _tapi.onEmailChanged(value);
      setState(() {});
    },
    onSubmitted: (_) => onSubmit?.call(),
    style: const TextStyle(fontSize: 14),
    decoration: InputDecoration(
      hintText: hint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
  );

  /// Línea de ayuda de 12 px: gris, verde (correcto) o roja (error).
  Widget _help(String text, _Feedback state) {
    final ct = context.ct;
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: state == _Feedback.none ? FontWeight.w400 : FontWeight.w600,
        color: switch (state) {
          _Feedback.none => ct.muted,
          _Feedback.ok => ct.success,
          _Feedback.bad => ct.danger,
        },
      ),
    );
  }

  /// Reglas en 2 columnas: ○ sin cumplir, ● en verde al cumplirse.
  Widget _rulesGrid() {
    final ct = context.ct;
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - 4) / 2;
        return Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            for (final (key, met) in _rules)
              SizedBox(
                width: width,
                child: Text(
                  '${met ? '●' : '○'} ${tr(key)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: met ? FontWeight.w600 : FontWeight.w400,
                    color: met ? ct.success : ct.muted,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _submitButton() {
    final ct = context.ct;
    return FilledButton(
      onPressed: _valid && !_loading ? _submit : null,
      style: FilledButton.styleFrom(
        backgroundColor: CT.primary,
        foregroundColor: Colors.white,
        // Mientras se registra se conserva el azul; antes de ser válido, gris suave.
        disabledBackgroundColor: _loading ? CT.primary : ct.soft,
        disabledForegroundColor: _loading ? Colors.white : ct.muted,
      ),
      child: _loading
          ? const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
            )
          : Text(tr('signupBtn')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CurveHeader(title: tr('suTitle'), showBack: true),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(22, 16, 22, 24 + bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Center(child: Tapi(controller: _tapi, prop: 'mail', size: 120)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(tr('language'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          const LanguageSwitch(),
                        ],
                      ),
                      _input(_email, tr('suEmail'), focus: _emailFocus),
                      _help(
                        switch (_emailState) {
                          _Feedback.none => tr('suHint'),
                          _Feedback.ok => tr('suOk'),
                          _Feedback.bad => tr('suDomain'),
                        },
                        _emailState,
                      ),
                      _input(_pass, tr('password'), focus: _passFocus, secret: true),
                      _rulesGrid(),
                      _input(
                        _confirm,
                        tr('confirmPass'),
                        focus: _confirmFocus,
                        secret: true,
                        action: TextInputAction.done,
                        onSubmit: _submit,
                      ),
                      if (_confirm.text.isNotEmpty)
                        _help(
                          tr(_matches ? 'match' : 'noMatch'),
                          _matches ? _Feedback.ok : _Feedback.bad,
                        ),
                      _submitButton(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
