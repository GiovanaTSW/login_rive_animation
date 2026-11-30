import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme/ct_theme.dart';
import '../widgets/product_grid.dart';
import '../widgets/tapi.dart';
import '../widgets/ui.dart';
import 'product_form_screen.dart';

/// Pide el acceso de administrador del servidor (si hace falta) y abre el panel.
Future<void> openAdmin(BuildContext context) async {
  if (!ApiService.isAdmin) {
    final ok = await showDialog<bool>(context: context, builder: (_) => const _AdminLogin());
    if (ok != true) return;
  }
  if (!context.mounted) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen()));
}

class _AdminLogin extends StatefulWidget {
  const _AdminLogin();

  @override
  State<_AdminLogin> createState() => _AdminLoginState();
}

class _AdminLoginState extends State<_AdminLogin> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _enter() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'invalid');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ApiService.adminLogin(_email.text.trim(), _pass.text);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.messageKey;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('adminTitle')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('adminSub'), style: TextStyle(color: context.ct.muted)),
              const SizedBox(height: 12),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(hintText: tr('email')),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _pass,
                obscureText: true,
                onSubmitted: (_) => _enter(),
                decoration: InputDecoration(hintText: tr('password')),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(tr(_error!), style: TextStyle(color: context.ct.danger)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('cancel'))),
          TextButton(onPressed: _loading ? null : _enter, child: Text(tr('adminEnter'))),
        ],
      );
}

/// Catálogo del administrador: crear, editar y eliminar.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  List<Product>? _products;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _errorKey = null);
    try {
      final products = await ApiService.fetchAdminProducts();
      if (mounted) setState(() => _products = products);
    } on ApiException catch (e) {
      if (mounted) setState(() => _errorKey = e.messageKey);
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
      if (mounted) showMessage(context, tr(e.messageKey), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_errorKey != null) {
      body = TapiMessage(title: tr(_errorKey!), mood: TapiMood.fail, actionLabel: tr('retry'), onAction: _load);
    } else if (_products == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = LayoutBuilder(
        builder: (context, box) => GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
          gridDelegate: productGridDelegate(box.maxWidth, admin: true),
          itemCount: _products!.length,
          itemBuilder: (context, i) {
            final p = _products![i];
            return ProductCard(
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
          },
        ),
      );
    }
    return Scaffold(
      body: Column(children: [CurvedHeader(title: tr('manage'), showBack: true), Expanded(child: body)]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: CT.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text(tr('newP')),
      ),
    );
  }
}
