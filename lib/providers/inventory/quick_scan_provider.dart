import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';

class QuickScanProvider extends ChangeNotifier {
  Product? product;
  List<Product> searchResults = [];
  bool isSearching = false;
  String? lookupError;
  bool isUpdating = false;
  String? updateError;

  // ── Public API ─────────────────────────────────────────────────────────────

  void reset() {
    product = null;
    lookupError = null;
    updateError = null;
    searchResults = [];
    notifyListeners();
  }

  void clearSearch() {
    searchResults = [];
    lookupError = null;
    notifyListeners();
  }

  void selectProduct(Product p) {
    product = p;
    searchResults = [];
    lookupError = null;
    notifyListeners();
  }

  /// POST /api/quick-scan/lookup  { code }
  Future<void> lookupByCode(String code, Map<String, String> headers) async {
    isSearching = true;
    lookupError = null;
    product = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('${AppConfig.apiBase}/quick-scan/lookup'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'code': code}),
      );

      debugPrint('[QUICK_SCAN] lookup ${resp.statusCode}');
      debugPrint('[QUICK_SCAN] body: ${resp.body}');

      if (resp.statusCode == 200) {
        final raw = (jsonDecode(resp.body)['data'] as Map<String, dynamic>?)!;
        product = Product.fromJson(raw);
      } else if (resp.statusCode == 404) {
        lookupError = 'Product not found';
      } else {
        lookupError = _parseError(
          resp.body,
          fallback: 'Lookup failed (${resp.statusCode})',
        );
      }
    } catch (e) {
      lookupError = e.toString();
      debugPrint('[QUICK_SCAN] lookupByCode error: $e');
    }

    isSearching = false;
    notifyListeners();
  }

  /// GET /api/quick-scan/search?q=...&per_page=10
  Future<void> searchProducts(String query, Map<String, String> headers) async {
    if (query.isEmpty) {
      clearSearch();
      return;
    }

    isSearching = true;
    notifyListeners();

    try {
      final uri = Uri.parse(
        '${AppConfig.apiBase}/quick-scan/search',
      ).replace(queryParameters: {'q': query, 'per_page': '10'});

      final resp = await http.get(
        uri,
        headers: {...headers, 'Accept': 'application/json'},
      );

      if (resp.statusCode == 200) {
        final List raw = (jsonDecode(resp.body)['data'] as List?) ?? [];
        searchResults = raw
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[QUICK_SCAN] searchProducts error: $e');
    }

    isSearching = false;
    notifyListeners();
  }

  /// POST /api/quick-scan/deduct
  /// { product_id, mode, value, action_type }
  Future<bool> deduct({
    required Map<String, String> headers,
    required String actionType, // 'service' | 'waste'
    required double inputValue, // qty or percent — server calculates new qty
    required String mode, // 'number' | 'percent'
  }) async {
    if (product == null) return false;

    isUpdating = true;
    updateError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('${AppConfig.apiBase}/quick-scan/deduct'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'product_id': product!.id,
          'mode': mode,
          'value': inputValue,
          'action_type': actionType,
          // Fallback in case the route is outside the context-headers middleware
          if (headers['X-Establishment-ID'] != null)
            'estb_id': int.tryParse(headers['X-Establishment-ID']!),
          if (headers['X-Section-ID'] != null)
            'section_id': int.tryParse(headers['X-Section-ID']!),
        }),
      );

      debugPrint('[QUICK_SCAN] deduct ${resp.statusCode}: ${resp.body}');

      if (resp.statusCode == 200) {
        isUpdating = false;
        notifyListeners();
        return true;
      }

      updateError = _parseError(resp.body, fallback: 'Failed to deduct stock');
    } catch (e) {
      updateError = e.toString();
      debugPrint('[QUICK_SCAN] deduct error: $e');
    }

    isUpdating = false;
    notifyListeners();
    return false;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  String _parseError(String body, {String fallback = 'An error occurred'}) {
    try {
      final j = jsonDecode(body) as Map;
      if (j['message'] != null) return j['message'].toString();
      if (j['errors'] != null) {
        final errors = j['errors'] as Map;
        final first = errors.values.first;
        return first is List ? first.first.toString() : first.toString();
      }
    } catch (_) {}
    return fallback;
  }
}
