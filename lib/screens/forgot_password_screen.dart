import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../theme/ct_theme.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';

/// Recuperación de contraseña con Firebase.
/// Al enviar muestra un comprobante (correo enmascarado, fecha/hora, servicio
/// y estado) que sirve como evidencia aunque la cuenta sea de prueba.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _loading = false;
  String? _error;
  _Receipt? _receipt;

  Future<void> _send() async {
    final email = _email.text.trim().toLowerCase();
    if (email.isEmpty) {
      setState(() => _error = 'fgEmpty');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      // Solo se avisa del formato o de la red; el resto se trata igual que un
      // envío correcto para no revelar si la cuenta existe (OWASP).
      if (e.code == 'invalid-email' || e.code == 'network-request-failed') {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = e.code == 'invalid-email' ? 'fgFormat' : 'offline';
        });
        return;
      }
    } catch (_) {
      // Otro error: misma respuesta genérica.
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _receipt = _Receipt(email, DateTime.now());
    });
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _receipt == null ? _form() : _receiptView(_receipt!),
              ),
            ),
          ),
        ),
      );

  Widget _title(String key) => Text(tr(key),
      textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800));

  Widget _lead(String key) =>
      Text(tr(key), textAlign: TextAlign.center, style: TextStyle(color: context.ct.muted));

  Widget _form() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(alignment: Alignment.centerLeft, child: CTBackButton()),
          const Center(child: Tapi(prop: 'mail')),
          const SizedBox(height: 12),
          _title('fgTitle'),
          const SizedBox(height: 6),
          _lead('fgLead'),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'correo@tecdesoftware.edu.mx',
              prefixIcon: const Icon(Icons.email_outlined),
              errorText: _error == null ? null : tr(_error!),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _send,
            child: _loading
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 3))
                : Text(tr('fgBtn')),
          ),
        ],
      );

  Widget _receiptView(_Receipt r) {
    String two(int n) => n.toString().padLeft(2, '0');
    final d = r.at;
    final when = '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}:${two(d.second)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: Tapi(mood: TapiMood.ok, prop: 'mail')),
        const SizedBox(height: 12),
        _title('fgSent'),
        const SizedBox(height: 6),
        _lead('fgSentSub'),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr('receipt'),
                    style: TextStyle(
                        fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.bold, color: context.ct.muted)),
                const Divider(),
                _row(tr('email'), _mask(r.email)),
                _row(tr('rDate'), when),
                _row(tr('rService'), 'Firebase Authentication'),
                _row(tr('rMethod'), 'sendPasswordResetEmail'),
                _row(tr('rState'), tr('rDone')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('toLogin'))),
        TextButton(onPressed: () => setState(() => _receipt = null), child: Text(tr('otherEmail'))),
      ],
    );
  }

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 110, child: Text(label, style: TextStyle(color: context.ct.muted))),
            Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );

  /// gio.diaz@dominio.com -> gi*****@dominio.com
  String _mask(String email) {
    final at = email.indexOf('@');
    if (at <= 2) return email;
    return '${email.substring(0, 2)}${'*' * (at - 2)}${email.substring(at)}';
  }
}

class _Receipt {
  _Receipt(this.email, this.at);
  final String email;
  final DateTime at;
}
