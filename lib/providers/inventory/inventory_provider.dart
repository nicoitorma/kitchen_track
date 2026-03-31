import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';

class InventoryProvider extends ChangeNotifier {
  List<Product> products = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  String? error;

  int _currentPage = 1;
  int _lastPage = 1;
  String _search = '';
  Map<String, String> _headers = {};

  bool get hasMore => _currentPage < _lastPage;

  // ── Public API ────────────────────────────────────────────────────────────

  /// Initial load / filter change. Resets to page 1.
  Future<void> fetchProducts(
    Map<String, String> headers, {
    String search = '',
  }) async {
    _headers = headers;
    _search = search;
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
      debugPrint('[INVENTORY] $e');
    }

    isLoading = false;
    notifyListeners();
  }

  /// Load next page (called by the scroll listener).
  Future<void> loadMore() async {
    if (isLoadingMore || !hasMore) return;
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

  /// Deletes a product by ID. Returns true on success.
  Future<bool> deleteProduct(int productId) async {
    try {
      final resp = await http.delete(
        Uri.parse('${AppConfig.apiBase}/products/$productId'),
        headers: {..._headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200 || resp.statusCode == 204) {
        products.removeWhere((p) => p.id == productId);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('[INVENTORY] deleteProduct: $e');
    }
    return false;
  }

  // ── Internals ─────────────────────────────────────────────────────────────

  Future<_PageResult> _fetchPage(int page) async {
    final uri = Uri.parse('${AppConfig.apiBase}/products').replace(
      queryParameters: {
        'page': '$page',
        'per_page': '${AppConfig.pageSize}',
        if (_search.isNotEmpty) 'search': _search,
      },
    );

    final response = await http.get(uri, headers: _headers);

    debugPrint('[INVENTORY] ${response.statusCode} $uri');

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      final List raw = body is List ? body : (body['data'] as List? ?? []);
      debugPrint('[INVENTORY] fetched $body');
      final rawLastPage = body['meta']?['last_page'];
      final lastPage = rawLastPage is double
          ? rawLastPage.toInt()
          : int.tryParse(rawLastPage?.toString() ?? '') ?? 1;

      return _PageResult(
        items: raw
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList(),
        lastPage: lastPage,
      );
    }
    throw Exception('${response.statusCode}: ${response.body}');
  }
}

class _PageResult {
  final List<Product> items;
  final int lastPage;
  const _PageResult({required this.items, required this.lastPage});
}
