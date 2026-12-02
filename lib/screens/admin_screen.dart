import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme/ct_theme.dart';
import '../widgets/brand.dart';
import '../widgets/product_grid.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';
import 'product_form_screen.dart';

/// Pestaña "Gestionar" de la cuenta de administrador (vista `manage` del diseño):
/// buscar, filtrar por categoría, crear, editar y eliminar. Cada acción se guarda
/// primero en Spring Boot + PostgreSQL y solo entonces se recarga la lista.
class AdminCatalogView extends StatefulWidget {
  const AdminCatalogView({super.key});

  @override
  State<AdminCatalogView> createState() => _AdminCatalogViewState();
}

class _AdminCatalogViewState extends State<AdminCatalogView> {
  final _search = TextEditingController();
  List<Product>? _products;
  String? _errorKey;
  String _type = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _errorKey = null);
    try {
      final products = await ApiService.fetchAdminProducts();
      if (mounted) setState(() => _products = products);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorKey = e.messageKey);
    } catch (_) {
      if (mounted) setState(() => _errorKey = 'h500');
    }
  }

  Future<void> _openForm([Product? product]) async {
    final message = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ProductFormScreen(product: product)),
    );
    if (message == null || !mounted) return;
    showMessage(context, tr(message));
    _load();
  }

  Future<void> _delete(Product p) async {
    final yes = await confirm(context,
        title: tr('pdelQ'), body: '${p.name}\n\n${tr('pdelD')}', yes: tr('delete'), danger: true);
    if (!yes) return;
    try {
      await ApiService.deleteProduct(p.id);
      if (!mounted) return;
      showMessage(context, tr('deletedP'));
      _load();
    } on ApiException catch (e) {
      // Nada se borró: la lista se queda como estaba.
      if (mounted) showMessage(context, tr(e.messageKey), error: true);
    }
  }

  String _plain(String s) {
    var out = s.toLowerCase();
    const from = 'áéíóúüñ';
    const to = 'aeiouun';
    for (var i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    return out.replaceAll(RegExp(r'[^a-z0-9 ]'), '').trim();
  }

  List<Product> get _visible {
    final q = _plain(_search.text);
    return (_products ?? const <Product>[])
        .where((p) => (_type == 'all' || p.type == _type) && _plain('${p.name} ${p.description}').contains(q))
        .toList();
  }

  Widget _header() => CurveHeader(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const FlowerLogo(size: 36, color: CT.periwinkle),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tr('manage'),
                          style: const TextStyle(color: CT.cloud, fontSize: 18, fontWeight: FontWeight.w800)),
                      Text(tr('roleA'),
                          style: const TextStyle(color: CT.periwinkle, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: tr('search'), prefixIcon: const Icon(Icons.search)),
            ),
          ],
        ),
      );

  Widget _categories() {
    final types = {'all': 'all', ...productTypes};
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          for (final t in types.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoicePills(
                options: {t.key: tr(t.value)},
                selected: _type,
                onSelected: (v) => setState(() => _type = v),
              ),
            ),
        ],
      ),
    );
  }

  Widget _card(Product p) => ProductCard(
        product: p,
        admin: true,
        onTap: () => _openForm(p),
        actions: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(tooltip: tr('edit'), onPressed: () => _openForm(p), icon: const Icon(Icons.edit_outlined)),
            IconButton(
              tooltip: tr('delete'),
              onPressed: () => _delete(p),
              icon: Icon(Icons.delete_outline, color: context.ct.danger),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_errorKey != null) {
      body = TapiMessage(
        title: tr(_errorKey!),
        subtitle: _errorKey == 'serverDown' ? tr('serverDownSub') : null,
        mood: TapiMood.fail,
        actionLabel: tr('retry'),
        onAction: () {
          setState(() => _products = null);
          _load();
        },
      );
    } else if (_products == null) {
      body = const Center(child: Tapi(prop: 'search'));
    } else {
      final visible = _visible;
      body = RefreshIndicator(
        onRefresh: _load,
        child: LayoutBuilder(
          builder: (context, box) => CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _categories()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: Text(tr('newP')),
                  ),
                ),
              ),
              if (visible.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: TapiMessage(title: tr('noResults')))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  sliver: SliverGrid.builder(
                    gridDelegate: productGridDelegate(box.maxWidth, admin: true),
                    itemCount: visible.length,
                    itemBuilder: (context, i) => _card(visible[i]),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return Column(children: [_header(), Expanded(child: body)]);
  }
}
