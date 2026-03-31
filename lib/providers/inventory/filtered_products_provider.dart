import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';

enum ProductFilter { expired, lowStock }

class FilteredProductsProvider extends ChangeNotifier {
  List<Product> products = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  String? error;

  int _currentPage = 1;
  int _lastPage = 1;
  Map<String, String> _headers = {};
  ProductFilter? _currentFilter;

  bool get hasMore => _currentPage < _lastPage;

  String _endpoint(ProductFilter f) => f == ProductFilter.expired
      ? '${AppConfig.apiBase}/products/expired'
      : '${AppConfig.apiBase}/products/low-stocks';

  // ── Public API ─────────────────────────────────────────────────────────────

  Future<void> fetchProducts(
    Map<String, String> headers,
    ProductFilter filter,
  ) async {
    _headers = headers;
    _currentFilter = filter;
    _currentPage = 1;
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final result = await _fetchPage(1);
      products = result.items;
      _lastPage = result.lastPage;
    } catch (e) {
      error = e.toString();
      debugPrint('[FILTERED] $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (isLoadingMore || !hasMore || _currentFilter == null) return;
    isLoadingMore = true;
    notifyListeners();

    try {
      final next = _currentPage + 1;
      final result = await _fetchPage(next);
      products.addAll(result.items);
      _currentPage = next;
      _lastPage = result.lastPage;
    } catch (_) {}

    isLoadingMore = false;
    notifyListeners();
  }

  /// DELETE /api/products/{id}
  Future<bool> deleteProduct(int id) async {
    try {
      final resp = await http.delete(
        Uri.parse('${AppConfig.apiBase}/products/$id'),
        headers: {..._headers, 'Accept': 'application/json'},
      );
      debugPrint('[FILTERED] delete ${resp.statusCode}');
      if (resp.statusCode == 200 || resp.statusCode == 204) {
        products.removeWhere((p) => p.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('[FILTERED] delete error: $e');
    }
    return false;
  }

  /// PUT /api/products/{id} — adds addQty to current qty.
  Future<bool> topUp(Product product, double addQty) async {
    final newQty = product.qty + addQty;

    final body = <String, dynamic>{
      'name': product.name,
      'description': product.description ?? '',
      'prepared_by': product.preparedBy ?? '',
      'qty': newQty,
      'qty_alert': product.qtyAlert,
      if (product.categoryId != null) 'category_id': product.categoryId,
      if (product.locationId != null) 'location_id': product.locationId,
      if (product.storageId != null) 'storage_id': product.storageId,
      if (product.unitId != null) 'unit_id': product.unitId,
      if (product.supplierId != null) 'supplier_id': product.supplierId,
      if (product.expiry != null)
        'expiry': DateFormat('yyyy-MM-dd').format(product.expiry!),
      if (product.defrostDate != null)
        'defrost_date': DateFormat('yyyy-MM-dd').format(product.defrostDate!),
    };

    try {
      final resp = await http.put(
        Uri.parse('${AppConfig.apiBase}/products/${product.id}'),
        headers: {
          ..._headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );
      debugPrint('[FILTERED] topUp ${resp.statusCode}: ${resp.body}');

      if (resp.statusCode == 200) {
        // Refresh so the product disappears if it no longer qualifies
        if (_currentFilter != null) {
          await fetchProducts(_headers, _currentFilter!);
        }
        return true;
      }
    } catch (e) {
      debugPrint('[FILTERED] topUp error: $e');
    }
    return false;
  }

  // ── Internals ──────────────────────────────────────────────────────────────

  Future<_PageResult> _fetchPage(int page) async {
    final uri = Uri.parse(_endpoint(_currentFilter!)).replace(
      queryParameters: {
        'page': '$page',
        'per_page': '${AppConfig.pageSize}',
      },
    );

    final resp = await http.get(
      uri,
      headers: {..._headers, 'Accept': 'application/json'},
    );
    debugPrint('[FILTERED] ${resp.statusCode} $uri');

    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body);
      final List raw = body is List ? body : (body['data'] as List? ?? []);
      final rawLast = body['meta']?['last_page'];
      final lastPage = rawLast is num
          ? rawLast.toInt()
          : int.tryParse(rawLast?.toString() ?? '') ?? 1;

      return _PageResult(
        items: raw
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList(),
        lastPage: lastPage,
      );
    }
    throw Exception('${resp.statusCode}: ${resp.body}');
  }
}

class _PageResult {
  final List<Product> items;
  final int lastPage;
  const _PageResult({required this.items, required this.lastPage});
}
