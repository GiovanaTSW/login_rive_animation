import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../models/product.dart';
import '../services/cart.dart';
import '../theme/ct_theme.dart';
import '../widgets/product_grid.dart';
import '../widgets/ui.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late String _material;
  late final TextEditingController _custom;
  late String _tech;
  final _notes = TextEditingController();
  int _quantity = 1;
  String? _materialError;

  Product get p => widget.product;

  @override
  void initState() {
    super.initState();
    // Se preselecciona el material configurado por el administrador.
    final m = p.material;
    _material = m.isEmpty || m == 'Acrílico'
        ? 'Acrílico'
        : m == 'MDF'
            ? 'MDF'
            : 'Otros';
    _custom = TextEditingController(text: _material == 'Otros' && m != 'Otros' ? m : '');
    _tech = p.type == 'STICKER' || p.type == 'QR_TAG' ? 'QR' : 'NFC';
  }

  @override
  void dispose() {
    _custom.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _add() {
    final material = _material == 'Otros' ? _custom.text.trim() : _material;
    if (material.isEmpty) {
      setState(() => _materialError = 'matReq');
      return;
    }
    cart.add(CartItem(
      product: p,
      quantity: _quantity,
      material: material,
      tech: _tech,
      notes: _notes.text.trim(),
    ));
    showMessage(context, tr('added'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Stack(
                    children: [
                      SizedBox(height: 300, width: double.infinity, child: ProductImage(url: p.imageUrl, iconSize: 90)),
                      const SafeArea(child: Padding(padding: EdgeInsets.all(12), child: CTBackButton())),
                      Positioned(
                        right: 14,
                        bottom: 14,
                        child: Chip(
                          avatar: const Icon(Icons.contactless, size: 16, color: CT.cloud),
                          label: Text(_tech == 'BOTH' ? 'NFC + QR' : _tech),
                          backgroundColor: CT.ink,
                          labelStyle: const TextStyle(color: CT.cloud, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [CategoryBadge(p.type), StockLabel(product: p)],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(p.name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(width: 10),
                            Text(money(p.price),
                                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: context.ct.accent)),
                          ],
                        ),
                        if (p.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(p.description, style: TextStyle(color: context.ct.muted)),
                        ],
                        if (p.variant.isNotEmpty) ...[
                          FieldLabel(tr('variant')),
                          Text(p.variant),
                        ],
                        FieldLabel(tr('material')),
                        ChoicePills(
                          options: {'Acrílico': tr('mAcr'), 'MDF': 'MDF', 'Otros': tr('mOther')},
                          selected: _material,
                          onSelected: (v) => setState(() {
                            _material = v;
                            _materialError = null;
                          }),
                        ),
                        if (_material == 'Otros')
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: TextField(
                              controller: _custom,
                              maxLength: 40,
                              decoration: InputDecoration(
                                hintText: tr('matAsk'),
                                errorText: _materialError == null ? null : tr(_materialError!),
                              ),
                            ),
                          ),
                        FieldLabel(tr('tech')),
                        ChoicePills(
                          options: {'NFC': 'NFC', 'QR': 'QR', 'BOTH': tr('both')},
                          selected: _tech,
                          onSelected: (v) => setState(() => _tech = v),
                        ),
                        FieldLabel(tr('notesAsk')),
                        TextField(
                          controller: _notes,
                          maxLines: 3,
                          maxLength: 400,
                          decoration: InputDecoration(hintText: tr('notesHint')),
                        ),
                        Text(tr('madeTo'), style: TextStyle(fontSize: 12, color: context.ct.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: context.ct.surface,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    IconButton.outlined(
                      tooltip: tr('less'),
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    // Ancho fijo para que nada se mueva al cambiar la cantidad.
                    SizedBox(
                      width: 40,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        child: Text('$_quantity',
                            key: ValueKey(_quantity),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: tr('more'),
                      onPressed: _quantity < 100 ? () => setState(() => _quantity++) : null,
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: p.soldOut ? null : _add,
                        child: FittedBox(
                          child: Text(p.soldOut ? tr('soldOut') : '${tr('add')} · ${money(p.price * _quantity)}'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
