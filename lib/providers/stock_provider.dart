import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';

// ── Cart item ─────────────────────────────────────────────────────────────────

class CartItem {
  final String productName;
  double qty;
  int unitId;
  String unitName;
  final int fromLocationId;
  final String fromLocationName;

  CartItem({
    required this.productName,
    required this.qty,
    required this.unitId,
    required this.unitName,
    required this.fromLocationId,
    required this.fromLocationName,
  });
}

// ── Provider ──────────────────────────────────────────────────────────────────

class StockProvider extends ChangeNotifier {
  final String _base = AppConfig.apiBase;

  // ── Locations (for source picker) ────────────────────────────────────────
  List<Map<String, dynamic>> allLocations = [];

  // ── Source products (request flow) ──────────────────────────────────────
  List<Product> sourceProducts = [];
  bool isLoadingProducts = false;
  String? productsError;
  bool showLowStockOnly = false;

  List<Product> get filteredProducts => showLowStockOnly
      ? sourceProducts.where((p) => p.isLow || p.isCritical).toList()
      : sourceProducts;

  // ── Units ────────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> units = [];

  // ── Cart ─────────────────────────────────────────────────────────────────
  final List<CartItem> cart = [];
  int get cartCount => cart.length;

  // ── Transfers (dispatch) ─────────────────────────────────────────────────
  List<Map<String, dynamic>> transfers = [];
  bool isLoadingTransfers = false;
  String? transfersError;

  // ── Incoming (receive) ───────────────────────────────────────────────────
  List<Map<String, dynamic>> incoming = [];
  bool isLoadingIncoming = false;
  String? incomingError;

  // ── Saving ───────────────────────────────────────────────────────────────
  bool isSaving = false;
  String? saveError;

  // ── Locations ────────────────────────────────────────────────────────────

  Future<void> fetchAllLocations(Map<String, String> headers) async {
    try {
      final resp = await http.get(
        Uri.parse('$_base/locations'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        allLocations = List<Map<String, dynamic>>.from(list);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[STOCK] fetchAllLocations: $e');
    }
  }

  // ── Source products ───────────────────────────────────────────────────────

  Future<void> fetchSourceProducts(
    int locationId,
    Map<String, String> headers,
  ) async {
    isLoadingProducts = true;
    productsError = null;
    notifyListeners();

    try {
      final resp = await http.get(
        Uri.parse('$_base/products?per_page=100'),
        headers: {...headers, 'X-Location-ID': locationId.toString()},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        sourceProducts = List<Map<String, dynamic>>.from(
          list,
        ).map((j) => Product.fromJson(j)).toList();
      } else {
        productsError = 'Failed to load products (${resp.statusCode})';
      }
    } catch (e) {
      productsError = 'Network error. Check your connection.';
      debugPrint('[STOCK] fetchSourceProducts: $e');
    }

    isLoadingProducts = false;
    notifyListeners();
  }

  void toggleLowStockFilter() {
    showLowStockOnly = !showLowStockOnly;
    notifyListeners();
  }

  // ── Units ─────────────────────────────────────────────────────────────────

  Future<void> fetchUnits(Map<String, String> headers) async {
    if (units.isNotEmpty) return;
    try {
      final resp = await http.get(
        Uri.parse('$_base/units'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        units = List<Map<String, dynamic>>.from(list);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[STOCK] fetchUnits: $e');
    }
  }

  // ── Cart ──────────────────────────────────────────────────────────────────

  bool isInCart(String productName, int fromLocationId) => cart.any(
    (c) => c.productName == productName && c.fromLocationId == fromLocationId,
  );

  void addToCart(
    String productName,
    double qty,
    int unitId,
    String unitName,
    int fromLocationId,
    String fromLocationName,
  ) {
    final idx = cart.indexWhere(
      (c) => c.productName == productName && c.fromLocationId == fromLocationId,
    );
    if (idx >= 0) {
      cart[idx].qty = qty;
    } else {
      cart.add(
        CartItem(
          productName: productName,
          qty: qty,
          unitId: unitId,
          unitName: unitName,
          fromLocationId: fromLocationId,
          fromLocationName: fromLocationName,
        ),
      );
    }
    notifyListeners();
  }

  void removeFromCart(int index) {
    cart.removeAt(index);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  Future<bool> submitRequests(
    Map<String, String> headers,
    int toLocationId,
  ) async {
    if (cart.isEmpty) return false;
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/stock/requests'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'requests': cart
              .map(
                (c) => {
                  'product_name': c.productName,
                  'qty': c.qty,
                  'unit_id': c.unitId,
                  'from_location_id': c.fromLocationId,
                  'to_location_id': toLocationId,
                },
              )
              .toList(),
        }),
      );

      if (resp.statusCode == 200 || resp.statusCode == 201) {
        clearCart();
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[STOCK] submitRequests: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Transfers (dispatch) ──────────────────────────────────────────────────

  Future<void> fetchTransfers(
    Map<String, String> headers, {
    int? locationId,
  }) async {
    isLoadingTransfers = true;
    transfersError = null;
    notifyListeners();

    try {
      final resp = await http.get(
        Uri.parse('$_base/stock/transfers?status=Pending&per_page=50'),
        headers: {
          ...headers,
          'Accept': 'application/json',
          if (locationId != null) 'X-Location-ID': locationId.toString(),
        },
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        transfers = List<Map<String, dynamic>>.from(list);
      } else {
        transfersError = 'Failed to load (${resp.statusCode})';
      }
    } catch (e) {
      transfersError = 'Network error.';
      debugPrint('[STOCK] fetchTransfers: $e');
    }

    isLoadingTransfers = false;
    notifyListeners();
  }

  /// Returns matching products at the current (dispatcher's) location.
  Future<List<Product>> fetchProductsForDispatch(
    String productName,
    Map<String, String> headers,
  ) async {
    try {
      final uri = Uri.parse(
        '$_base/products',
      ).replace(queryParameters: {'search': productName, 'per_page': '20'});
      final resp = await http.get(uri, headers: headers);
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        return List<Map<String, dynamic>>.from(
          list,
        ).map((j) => Product.fromJson(j)).toList();
      }
    } catch (e) {
      debugPrint('[STOCK] fetchProductsForDispatch: $e');
    }
    return [];
  }

  Future<bool> dispatch(
    int requestId,
    int productId,
    Map<String, String> headers,
  ) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/stock/transfers/$requestId/dispatch'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'product_id': productId}),
      );
      isSaving = false;
      if (resp.statusCode == 200) {
        transfers.removeWhere(
          (t) => t['id']?.toString() == requestId.toString(),
        );
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
      notifyListeners();
      return false;
    } catch (e) {
      saveError = 'Network error.';
      isSaving = false;
      notifyListeners();
      return false;
    }
  }

  /// Returns success message or null on failure (sets saveError).
  Future<String?> scanDispatch(
    String uid,
    Map<String, String> headers, {
    int? locationId,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/stock/scan-dispatch'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'uid': uid,
          if (locationId != null) 'location_id': locationId,
        }),
      );
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      isSaving = false;
      if (resp.statusCode == 200) {
        notifyListeners();
        return body['message']?.toString() ?? 'Dispatch successful.';
      }
      saveError = body['message']?.toString() ?? 'Dispatch failed.';
      notifyListeners();
      return null;
    } catch (e) {
      saveError = 'Network error.';
      isSaving = false;
      notifyListeners();
      return null;
    }
  }

  // ── Incoming (receive) ────────────────────────────────────────────────────

  Future<void> fetchIncoming(
    Map<String, String> headers, {
    int? locationId,
  }) async {
    isLoadingIncoming = true;
    incomingError = null;
    notifyListeners();

    try {
      final resp = await http.get(
        Uri.parse('$_base/stock/incoming?per_page=50'),
        headers: {
          ...headers,
          'Accept': 'application/json',
          if (locationId != null) 'X-Location-ID': locationId.toString(),
        },
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        incoming = List<Map<String, dynamic>>.from(list);
      } else {
        incomingError = 'Failed to load (${resp.statusCode})';
      }
    } catch (e) {
      incomingError = 'Network error.';
      debugPrint('[STOCK] fetchIncoming: $e');
    }

    isLoadingIncoming = false;
    notifyListeners();
  }

  Future<bool> receive(int requestId, Map<String, String> headers) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/stock/incoming/$requestId/receive'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      debugPrint('Receive response: ${resp.statusCode} ${resp.body}');
      isSaving = false;
      if (resp.statusCode == 200) {
        incoming.removeWhere(
          (i) => i['id']?.toString() == requestId.toString(),
        );
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
      notifyListeners();
      return false;
    } catch (e) {
      saveError = 'Network error.';
      isSaving = false;
      notifyListeners();
      return false;
    }
  }

  /// Returns success message or null on failure.
  Future<String?> scanReceive(
    String code,
    Map<String, String> headers, {
    int? locationId,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/stock/scan-receive'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'code': code,
          if (locationId != null) 'location_id': locationId,
        }),
      );
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      isSaving = false;
      if (resp.statusCode == 200) {
        notifyListeners();
        return body['message']?.toString() ?? 'Received successfully.';
      }
      saveError = body['message']?.toString() ?? 'Receive failed.';
      notifyListeners();
      return null;
    } catch (e) {
      saveError = 'Network error.';
      isSaving = false;
      notifyListeners();
      return null;
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _parseError(String body) {
    try {
      final j = jsonDecode(body) as Map;
      if (j['message'] != null) return j['message'].toString();
      if (j['errors'] != null) {
        final errors = j['errors'] as Map;
        final first = errors.values.first;
        return first is List ? first.first.toString() : first.toString();
      }
    } catch (_) {}
    return 'An error occurred. Please try again.';
  }
}
