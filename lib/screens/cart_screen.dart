import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/strings.dart';
import '../models/product.dart';
import '../services/cart.dart';
import '../theme/ct_theme.dart';
import '../widgets/ui.dart';

Future<bool> openWhatsApp(String message) async {
  try {
    return await launchUrl(
      Cart.whatsappUri(message),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _address = TextEditingController(text: cart.address);

  @override
  void initState() {
    super.initState();
    cart.addListener(_syncAddress);
  }

  void _syncAddress() {
    if (cart.address != _address.text) _address.text = cart.address;
  }

  @override
  void dispose() {
    cart.removeListener(_syncAddress);
    _address.dispose();
    super.dispose();
  }

  Future<void> _checkout() async {
    final message = cart.orderMessage();
    final opened = await openWhatsApp(message);
    if (!mounted) return;
    if (!opened) showMessage(context, tr('waFail'), error: true);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderPreviewScreen(message: message)),
    );
  }

  Widget _line(CartItem item) => Card(
    elevation: 0,
    color: context.ct.surface,
    shape: RoundedRectangleBorder(
      borderRadius: tagRadius(),
      side: BorderSide(color: context.ct.border),
    ),
    child: Padding(
      padding: const EdgeInsets.all(10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: tagRadius(14),
            child: SizedBox.square(
              dimension: 64,
              child: ProductImage(url: item.product.imageUrl, iconSize: 28),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.product.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: tr('remove'),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => cart.remove(item),
                      icon: Icon(
                        Icons.delete_outline,
                        color: context.ct.danger,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${materialLabel(item.material)} · ${techLabel(item.tech)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (item.notes.isNotEmpty)
                  Text(
                    '“${item.notes}”',
                    style: TextStyle(fontSize: 12, color: context.ct.muted),
                  ),
                Row(
                  children: [
                    IconButton(
                      tooltip: tr('less'),
                      onPressed: () => cart.changeQuantity(item, -1),
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    SizedBox(
                      width: 28,
                      child: Text(
                        '${item.quantity}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: tr('more'),
                      onPressed: () => cart.changeQuantity(item, 1),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    Expanded(
                      child: Text(
                        money(item.total),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          color: context.ct.accent,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ); //@

  Widget _total() => Container(
    color: context.ct.surface,
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
    child: Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Text(tr('items')), Text('${cart.count}')],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              tr('subtotal'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            Text(
              money(cart.subtotal),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _checkout,
          icon: const Icon(Icons.chat_outlined),
          label: Text(tr('waBtn'), textAlign: TextAlign.center),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: cart,
    builder: (context, _) => Column(
      children: [
        CurveHeader(title: tr('cartTitle')),
        if (cart.items.isEmpty)
          Expanded(
            child: TapiMessage(
              title: tr('cartEmpty'),
              actionLabel: tr('seeCat'),
              onAction: widget.onBrowse,
            ),
          )
        else ...[
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
              children: [
                for (final item in cart.items) _line(item),
                FieldLabel(tr('address')),
                TextField(
                  controller: _address,
                  maxLines: 2,
                  maxLength: 300,
                  onChanged: (v) => cart.address = v,
                  decoration: InputDecoration(hintText: tr('addressHint')),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.ct.soft,
                    borderRadius: tagRadius(14),
                  ),
                  child: Text(
                    tr('waNote'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          _total(),
        ],
      ],
    ),
  );
}

/// Confirmación: muestra el mensaje generado. El carrito solo se vacía si la
/// persona confirma que lo envió.
class OrderPreviewScreen extends StatelessWidget {
  const OrderPreviewScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        CurveHeader(title: tr('waReady'), showBack: true),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(tr('waStep'), style: TextStyle(color: context.ct.muted)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.ct.soft,
                  borderRadius: tagRadius(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${tr('waTo')} $whatsappShown',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: context.ct.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      message,
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  if (!await openWhatsApp(message) && context.mounted) {
                    showMessage(context, tr('waFail'), error: true);
                  }
                },
                icon: const Icon(Icons.chat_outlined),
                label: Text(tr('waAgain')),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () {
                  cart.clear();
                  Navigator.pop(context);
                },
                child: Text(tr('waSent')),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(tr('waCart')),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
