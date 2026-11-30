/// Producto tal como lo entrega Spring Boot.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.price,
    required this.stock,
    required this.imageUrl,
    required this.material,
    required this.variant,
    required this.customizable,
    required this.active,
  });

  final int id;
  final String name;
  final String description;
  final String type;
  final double price;
  final int stock;
  final String imageUrl;
  final String material;
  final String variant;
  final bool customizable;
  final bool active;

  static const lowStockLimit = 50;
  bool get soldOut => stock <= 0;
  bool get lowStock => stock > 0 && stock < lowStockLimit;

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: (j['id'] as num).toInt(),
        name: j['name'] as String? ?? '',
        description: j['description'] as String? ?? '',
        type: j['type'] as String? ?? 'OTHER',
        price: (j['price'] as num?)?.toDouble() ?? 0,
        // Un servidor sin actualizar solo manda "inStock".
        stock: (j['stock'] as num?)?.toInt() ?? (j['inStock'] == true ? lowStockLimit : 0),
        imageUrl: j['imageUrl'] as String? ?? '',
        material: j['material'] as String? ?? '',
        variant: j['variant'] as String? ?? '',
        customizable: j['customizable'] as bool? ?? true,
        // El catálogo público no manda "active": solo devuelve activos.
        active: j['active'] as bool? ?? true,
      );
}

/// Tipos que acepta el backend, con su clave de texto.
const productTypes = <String, String>{
  'PLATE': 'cPlate',
  'KEYCHAIN': 'cKey',
  'STICKER': 'cSticker',
  'NFC_TAG': 'cNfc',
  'QR_TAG': 'cQr',
  'OTHER': 'cOther',
};

String money(double value) => '\$${value.toStringAsFixed(2)}';
