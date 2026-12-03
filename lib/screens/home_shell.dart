import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/session.dart';
import '../core/strings.dart';
import '../services/cart.dart';
import '../services/spotify_auth.dart';
import '../theme/ct_theme.dart';
import 'admin_screen.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

/// Pestañas según la cuenta de Firebase:
/// - administrador: Gestionar, Escanear, Ajustes
/// - cliente: Catálogo, Escanear, Carrito, Ajustes
/// Al cambiar de cuenta se crea un shell nuevo (otra `key`), así cada sesión vuelve a pedir el catálogo al servidor.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.userChanges(),
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, snapshot) {
          final user = snapshot.data;
          final role = roleFor(user);
          // Sin usuario de Firebase puede haber una sesión de Spotify, que siempre es de cliente.
          return _Shell(key: ValueKey('${user?.uid ?? spotifySession.profile?.id}-${role.name}'), role: role);
        },
      );
}

class _Shell extends StatefulWidget {
  const _Shell({super.key, required this.role});

  final AppRole role;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  final _navKey = GlobalKey<CurvedNavigationBarState>();
  int _tab = 0;

  bool get _admin => widget.role == AppRole.admin;

  Widget _icon(IconData icon, String label, bool selected) =>
      Icon(icon, color: selected ? Colors.white : CT.periwinkle, semanticLabel: tr(label));

  Widget _item(int index, IconData icon, String label, {bool cartBadge = false}) {
    final selected = _tab == index;
    Widget child = _icon(icon, label, selected);
    if (cartBadge) {
      child = ListenableBuilder(
        listenable: cart,
        builder: (_, _) => Badge(
          isLabelVisible: cart.count > 0,
          backgroundColor: CT.cloud,
          textColor: CT.ink,
          label: Text(cart.count > 99 ? '99+' : '${cart.count}'),
          child: _icon(icon, label, selected),
        ),
      );
    }
    if (selected) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        child,
        Text(tr(label), style: const TextStyle(color: CT.periwinkle, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            _admin ? const AdminCatalogView() : const CatalogScreen(),
            const ScanScreen(),
            if (!_admin) CartScreen(onBrowse: () => _navKey.currentState?.setPage(0)),
            const SettingsScreen(),
          ],
        ),
        bottomNavigationBar: CurvedNavigationBar(
          key: _navKey,
          index: _tab,
          height: 62,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          color: context.ct.header,
          buttonBackgroundColor: CT.primary,
          items: [
            _item(0, Icons.storefront_outlined, _admin ? 'navManage' : 'navCat'),
            _item(1, Icons.contactless_outlined, 'navScan'),
            if (!_admin) _item(2, Icons.shopping_cart_outlined, 'navCart', cartBadge: true),
            _item(_admin ? 2 : 3, Icons.person_outline, 'navSet'),
          ],
          onTap: (i) => setState(() => _tab = i),
        ),
      );
}
