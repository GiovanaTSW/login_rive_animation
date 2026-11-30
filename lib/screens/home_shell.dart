import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../services/cart.dart';
import '../theme/ct_theme.dart';
import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'scan_screen.dart';
import 'settings_screen.dart';

/// Las 4 pestañas del cliente.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _navKey = GlobalKey<CurvedNavigationBarState>();
  int _tab = 0;

  void _goTo(int tab) => _navKey.currentState?.setPage(tab);

  Widget _item(int index, IconData icon, String label) {
    final selected = _tab == index;
    Widget child = Icon(icon, color: selected ? Colors.white : CT.periwinkle, semanticLabel: tr(label));
    if (index == 2) {
      child = ListenableBuilder(
        listenable: cart,
        builder: (_, _) => Badge(
          isLabelVisible: cart.count > 0,
          backgroundColor: CT.cloud,
          textColor: CT.ink,
          label: Text(cart.count > 99 ? '99+' : '${cart.count}'),
          child: Icon(icon, color: selected ? Colors.white : CT.periwinkle, semanticLabel: tr(label)),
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
            const CatalogScreen(),
            const ScanScreen(),
            CartScreen(onBrowse: () => _goTo(0)),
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
            _item(0, Icons.storefront_outlined, 'navCat'),
            _item(1, Icons.contactless_outlined, 'navScan'),
            _item(2, Icons.shopping_cart_outlined, 'navCart'),
            _item(3, Icons.person_outline, 'navSet'),
          ],
          onTap: (i) => setState(() => _tab = i),
        ),
      );
}
