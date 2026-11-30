import 'package:flutter_test/flutter_test.dart';
import 'package:login_rive_animation/models/product.dart';
import 'package:login_rive_animation/services/cart.dart';

void main() {
  Product product({int stock = 80}) => Product.fromJson({
        'id': 1,
        'name': 'Llavero NFC',
        'type': 'KEYCHAIN',
        'price': 99.5,
        'stock': stock,
      });

  test('estado de existencias: poco stock con menos de 50, agotado con 0', () {
    expect(product(stock: 50).lowStock, isFalse);
    expect(product(stock: 49).lowStock, isTrue);
    expect(product(stock: 0).soldOut, isTrue);
    expect(product(stock: 0).lowStock, isFalse);
  });

  test('el carrito suma líneas iguales y separa las distintas', () {
    final cart = Cart();
    CartItem item(String tech) =>
        CartItem(product: product(), quantity: 1, material: 'MDF', tech: tech, notes: '');
    cart
      ..add(item('NFC'))
      ..add(item('NFC'))
      ..add(item('BOTH'));
    expect(cart.items.length, 2);
    expect(cart.count, 3);
    expect(cart.subtotal, 298.5);
  });

  test('el mensaje de WhatsApp lleva material, tecnología, notas y envío', () {
    final cart = Cart()
      ..add(CartItem(product: product(), quantity: 2, material: 'Acrílico', tech: 'BOTH', notes: 'Café & menú #1\nazul'))
      ..address = 'Calle Ejemplo 123';
    final message = cart.orderMessage();
    expect(message, contains('1. Llavero NFC x2 - \$199.00'));
    expect(message, contains('Material: Acrílico'));
    expect(message, contains('Tecnología: Ambos'));
    expect(message, contains('Notas: Café & menú #1 / azul'));
    expect(message, contains('Envío: Calle Ejemplo 123'));
    final uri = Cart.whatsappUri(message);
    expect(uri.host, 'wa.me');
    expect(uri.path, '/529991146410');
    expect(uri.queryParameters['text'], message);
  });
}
