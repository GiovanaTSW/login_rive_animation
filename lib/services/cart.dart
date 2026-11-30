import 'package:flutter/foundation.dart';

import '../core/config.dart';
import '../core/strings.dart';
import '../models/product.dart';

/// Material y tecnología elegidos se guardan sin traducir y se traducen al mostrar.
String materialLabel(String material) => switch (material) {
      'Acrílico' => tr('mAcr'),
      'Otros' => tr('mOther'),
      _ => material,
    };

String techLabel(String tech) => tech == 'BOTH' ? tr('both') : tech;

class CartItem {
  CartItem({
    required this.product,
    required this.quantity,
    required this.material,
    required this.tech,
    required this.notes,
  });

  final Product product;
  int quantity;
  final String material;
  final String tech;
  final String notes;

  double get total => product.price * quantity;
}

class Cart extends ChangeNotifier {
  final List<CartItem> items = [];
  String address = '';

  int get count => items.fold(0, (sum, i) => sum + i.quantity);
  double get subtotal => items.fold(0, (sum, i) => sum + i.total);

  void add(CartItem item) {
    final same = items.where((i) =>
        i.product.id == item.product.id &&
        i.material == item.material &&
        i.tech == item.tech &&
        i.notes == item.notes);
    if (same.isEmpty) {
      items.add(item);
    } else {
      same.first.quantity = (same.first.quantity + item.quantity).clamp(1, 100);
    }
    notifyListeners();
  }

  void changeQuantity(CartItem item, int step) {
    item.quantity = (item.quantity + step).clamp(1, 100);
    notifyListeners();
  }

  void remove(CartItem item) {
    items.remove(item);
    notifyListeners();
  }

  void clear() {
    items.clear();
    address = '';
    notifyListeners();
  }

  /// Resumen que se envía por WhatsApp.
  String orderMessage() {
    final lines = <String>[tr('waHello'), ''];
    for (var n = 0; n < items.length; n++) {
      final i = items[n];
      lines.add('${n + 1}. ${i.product.name} x${i.quantity} - ${money(i.total)}');
      if (i.product.variant.isNotEmpty) lines.add('   ${tr('variant')}: ${i.product.variant}');
      lines.add('   ${tr('material')}: ${materialLabel(i.material)}');
      lines.add('   ${tr('tech')}: ${techLabel(i.tech)}');
      if (i.notes.isNotEmpty) {
        lines.add('   ${tr('waNotes')}: ${i.notes.replaceAll(RegExp(r'\n+'), ' / ')}');
      }
    }
    lines.add('');
    if (address.trim().isNotEmpty) lines.add('${tr('waShip')}: ${address.trim()}');
    lines.add('${tr('subtotal')}: ${money(subtotal)}');
    lines.add(tr('waPay'));
    return lines.join('\n');
  }

  static Uri whatsappUri(String message) =>
      Uri.parse('https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}');
}

final cart = Cart();
