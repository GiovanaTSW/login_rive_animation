import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/strings.dart';
import '../services/cart.dart';
import '../services/spotify_auth.dart';
import '../theme/ct_theme.dart';
import '../widgets/ui.dart';
import 'login_screen.dart';
import 'welcome_screen.dart';

/// Perfil de Firebase, preferencias y sesión.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _leave(BuildContext context, Widget screen) {
    cart.clear();
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => screen), (_) => false);
  }

  Future<void> _signOut(BuildContext context) async {
    if (!await confirm(context, title: tr('outQ'), body: tr('outD'), yes: tr('yesOut'))) return;
    await FirebaseAuth.instance.signOut();
    await spotifySession.clear();
    if (context.mounted) _leave(context, const LoginScreen());
  }

  Future<void> _deleteAccount(BuildContext context) async {
    if (!await confirm(context, title: tr('delQ'), body: tr('delD'), yes: tr('delYes'), danger: true)) return;
    try {
      await FirebaseAuth.instance.currentUser?.delete();
      if (context.mounted) _leave(context, const WelcomeScreen());
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        showMessage(context, tr(e.code == 'requires-recent-login' ? 'delRecent' : 'h500'), error: true);
      }
    }
  }

  Widget _card(BuildContext context, List<Widget> children) => Card(
        elevation: 0,
        color: context.ct.surface,
        shape: RoundedRectangleBorder(borderRadius: tagRadius(), side: BorderSide(color: context.ct.border)),
        child: Column(children: children),
      );

  Widget _profile(BuildContext context, User? user) {
    // Sin usuario de Firebase, los datos vienen de la sesión de Spotify.
    final spotify = user == null ? spotifySession.profile : null;
    final email = user?.email ?? (spotify == null || spotify.email.isEmpty ? tr('noEmail') : spotify.email);
    final name = spotify?.name ??
        ((user?.displayName?.isNotEmpty ?? false) ? user!.displayName! : email.split('@').first);
    final photo = user?.photoURL ?? (spotify?.imageUrl.isNotEmpty ?? false ? spotify!.imageUrl : null);
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();
    final created = user?.metadata.creationTime;
    String two(int n) => n.toString().padLeft(2, '0');

    return _card(context, [
      Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: tagRadius(20),
              child: Container(
                width: 56,
                height: 56,
                color: CT.indigo,
                alignment: Alignment.center,
                child: photo == null
                    ? Text(initial,
                        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800))
                    : Image.network(
                        photo,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Text(initial, style: const TextStyle(color: Colors.white)),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text(email, style: TextStyle(color: context.ct.muted, fontSize: 13)),
                  const SizedBox(height: 6),
                  SelectableText(
                      spotify != null ? '${tr('spotifyId')}: ${spotify.id}' : '${tr('uid')}: ${user?.uid ?? '-'}',
                      style: TextStyle(color: context.ct.muted, fontSize: 11)),
                  if (created != null)
                    Text('${tr('since')}: ${two(created.day)}/${two(created.month)}/${created.year}',
                        style: TextStyle(color: context.ct.muted, fontSize: 11)),
                  if (spotify != null)
                    Text(tr('spotifyAccount'), style: TextStyle(color: context.ct.muted, fontSize: 11)),
                  const SizedBox(height: 8),
                  _rolePill(),
                ],
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  /// Etiqueta del rol (Administrador o Cliente) con la forma de etiqueta del diseño.
  Widget _rolePill() {
    final admin = roleFor(FirebaseAuth.instance.currentUser) == AppRole.admin;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: const BoxDecoration(
        color: CT.indigo,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
          bottomLeft: Radius.circular(8),
          bottomRight: Radius.circular(2),
        ),
      ),
      child: Text(tr(admin ? 'roleA' : 'roleC'),
          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          CurveHeader(title: tr('settings')),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 20),
              children: [
                _profile(context, FirebaseAuth.instance.currentUser),
                _card(context, [
                  ListTile(title: Text(tr('language')), trailing: const LanguageSwitch()),
                  ListTile(title: Text(tr('theme')), trailing: const ThemeSwitch()),
                ]),
                _card(context, [
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text(tr('logout')),
                    onTap: () => _signOut(context),
                  ),
                  // Eliminar cuenta es de Firebase; una sesión de Spotify solo se cierra.
                  if (FirebaseAuth.instance.currentUser != null)
                  ListTile(
                    leading: Icon(Icons.delete_forever_outlined, color: context.ct.danger),
                    title: Text(tr('delAcc'), style: TextStyle(color: context.ct.danger)),
                    onTap: () => _deleteAccount(context),
                  ),
                ]),
              ],
            ),
          ),
        ],
      );
}
