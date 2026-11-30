import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../models/product.dart';
import '../services/cart.dart';
import '../theme/ct_theme.dart';
import 'ui.dart';

/// "En stock", "Poco stock" (naranja, menos de 50) o "Agotado".
class StockLabel extends StatelessWidget {
  const StockLabel({super.key, required this.product, this.units = false});

  final Product product;

  /// El administrador ve el número exacto.
  final bool units;

  @override
  Widget build(BuildContext context) {
    final color = product.soldOut
        ? context.ct.danger
        : product.lowStock
            ? context.ct.warning
            : context.ct.success;
    final text = product.soldOut ? 'soldOut' : product.lowStock ? 'lowStock' : 'inStock';
    return Text(
      units ? '● ${product.stock} ${tr('units')}' : '● ${tr(text)}',
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    );
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.type, {super.key});

  final String type;

  @override
  Widget build(BuildContext context) => Container(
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
        child: Text(tr(productTypes[type] ?? 'cOther'),
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      );
}

/// Tarjeta de producto con imagen, nombre, categoría, precio y existencias.
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap, this.actions, this.admin = false});

  final Product product;
  final VoidCallback onTap;
  final Widget? actions;
  final bool admin;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: context.ct.surface,
        shape: RoundedRectangleBorder(borderRadius: tagRadius(), side: BorderSide(color: context.ct.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: tagRadius(16),
                    child: SizedBox.expand(child: ProductImage(url: product.imageUrl)),
                  ),
                ),
                const SizedBox(height: 6),
                CategoryBadge(product.type),
                const SizedBox(height: 4),
                Text(product.name,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (product.material.isNotEmpty)
                  Text('${tr('material')}: ${materialLabel(product.material)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: context.ct.muted)),
                StockLabel(product: product, units: admin),
                Text(money(product.price),
                    style: TextStyle(color: context.ct.accent, fontWeight: FontWeight.w800, fontSize: 16)),
                ?actions,
              ],
            ),
          ),
        ),
      );
}

/// Rejilla de 2 columnas (o más en pantallas anchas).
SliverGridDelegate productGridDelegate(double width, {bool admin = false}) =>
    SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: width > 900 ? 4 : width > 620 ? 3 : 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      mainAxisExtent: admin ? 320 : 280,
    );
