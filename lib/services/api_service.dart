import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../models/product.dart';

/// Error ya traducible: [messageKey] se pasa a tr(). Nunca se muestra el error crudo.
class ApiException implements Exception {
  const ApiException(this.messageKey, [this.status]);
  final String messageKey;
  final int? status;
}

/// Cambia cuando el administrador crea, edita o elimina: el catálogo se recarga.
final catalogVersion = ValueNotifier<int>(0);

/// Cliente de la API Click & Tap (Spring Boot).
class ApiService {
  static String? _adminToken;
  static bool get isAdmin => _adminToken != null;
  static void adminLogout() => _adminToken = null;

  static Future<dynamic> _call(String method, String path,
      {Map<String, dynamic>? body, bool auth = false}) async {
    final request = http.Request(method, Uri.parse('$apiBaseUrl$path'));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    if (auth && _adminToken != null) {
      request.headers['Authorization'] = 'Bearer $_adminToken';
    }

    final http.Response res;
    try {
      res = await http.Response.fromStream(
          await request.send().timeout(const Duration(seconds: 8)));
    } on TimeoutException {
      throw const ApiException('serverDown');
    } catch (_) {
      // ClientException, SocketException... : el servidor no responde.
      throw const ApiException('serverDown');
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    }
    if (res.statusCode == 401 && auth) _adminToken = null;
    final key = switch (res.statusCode) {
      400 => 'h400',
      401 => 'h401',
      403 => 'h403',
      404 => 'h404',
      409 => 'h409',
      429 => 'tooMany',
      _ => 'h500',
    };
    throw ApiException(key, res.statusCode);
  }

  static Future<List<Product>> _allPages(String path, {bool auth = false}) async {
    final products = <Product>[];
    var page = 0;
    var totalPages = 1;
    while (page < totalPages) {
      final body = await _call('GET', '$path?page=$page&size=50', auth: auth) as Map<String, dynamic>;
      products.addAll((body['items'] as List)
          .map((e) => Product.fromJson(e as Map<String, dynamic>)));
      totalPages = (body['totalPages'] as num?)?.toInt() ?? 1;
      page++;
    }
    return products;
  }

  /// GET /api/products (catálogo público).
  static Future<List<Product>> fetchProducts() => _allPages('/api/products');

  /// POST /api/auth/login: el CRUD exige un token con rol ADMIN del backend.
  static Future<void> adminLogin(String email, String password) async {
    try {
      final body = await _call('POST', '/api/auth/login',
          body: {'email': email, 'password': password}) as Map<String, dynamic>;
      if ((body['user'] as Map<String, dynamic>)['role'] != 'ADMIN') {
        throw const ApiException('notAdmin');
      }
      _adminToken = body['token'] as String;
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 400) throw const ApiException('invalid');
      rethrow;
    }
  }

  /// GET /api/admin/products: incluye los desactivados, que aquí se ocultan.
  static Future<List<Product>> fetchAdminProducts() async =>
      (await _allPages('/api/admin/products', auth: true)).where((p) => p.active).toList();

  /// POST /api/products
  static Future<void> createProduct(Map<String, dynamic> data) async {
    await _call('POST', '/api/products', body: data, auth: true);
    catalogVersion.value++;
  }

  /// PUT /api/products/{id}. El stock se ajusta aparte (PATCH) con la diferencia.
  static Future<void> updateProduct(Product old, Map<String, dynamic> data, int newStock) async {
    await _call('PUT', '/api/products/${old.id}', body: data, auth: true);
    final delta = newStock - old.stock;
    if (delta != 0) {
      await _call('PATCH', '/api/products/${old.id}/stock', body: {'delta': delta}, auth: true);
    }
    catalogVersion.value++;
  }

  /// DELETE /api/products/{id} (borrado lógico en el servidor).
  static Future<void> deleteProduct(int id) async {
    await _call('DELETE', '/api/products/$id', auth: true);
    catalogVersion.value++;
  }
}
