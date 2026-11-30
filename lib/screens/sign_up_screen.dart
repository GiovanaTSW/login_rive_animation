import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../theme/ct_theme.dart';
import '../widgets/rive_bear.dart';
import '../widgets/ui.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  final _bear = RiveBearController();
  bool _loading = false;

  static final _passRe = RegExp(
    r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{8,}$',
  );

  String? _validateEmail(String? v) {
    final e = (v ?? '').trim().toLowerCase();
    if (e.isEmpty) return tr('suEmailReq');
    if (!RegExp(r'^[^\s@]+@tecdesoftware\.edu\.mx$').hasMatch(e))
      return tr('suDomain');
    return null;
  }

  String? _validatePass(String? v) =>
      _passRe.hasMatch(v ?? '') ? null : tr('suPass');

  String? _validateConfirm(String? v) => v == _pass.text ? null : tr('noMatch');

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      _bear.fail();
      return;
    }
    setState(() => _loading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email.text.trim().toLowerCase(),
        password: _pass.text,
      );
      // createUser inicia sesión automáticamente: cerrarla y volver al login.
      await FirebaseAuth.instance.signOut();
      _bear.success();
      await Future.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;
      showMessage(context, tr('created'));
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      _bear.fail();
      if (mounted) {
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
    _bear.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String hint,
    IconData icon,
    String? Function(String?) validator, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Focus(
      onFocusChange: (focused) => _bear.handsUp(focused && secret),
      child: TextFormField(
        controller: controller,
        obscureText: secret,
        validator: validator,
        keyboardType: secret ? null : TextInputType.emailAddress,
        onChanged: secret ? null : _bear.look,
        decoration: InputDecoration(hintText: hint, prefixIcon: Icon(icon)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [CTBackButton(), Spacer(), LanguageSwitch()],
                  ),
                  Text(
                    tr('suTitle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _field(
                    _email,
                    'correo@tecdesoftware.edu.mx',
                    Icons.email_outlined,
                    _validateEmail,
                  ),
                  _field(
                    _pass,
                    tr('password'),
                    Icons.lock_outline,
                    _validatePass,
                    secret: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      tr('suRules'),
                      style: TextStyle(fontSize: 12, color: context.ct.muted),
                    ),
                  ),
                  _field(
                    _confirm,
                    tr('confirmPass'),
                    Icons.lock_outline,
                    _validateConfirm,
                    secret: true,
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 3),
                          )
                        : Text(tr('signupBtn')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
