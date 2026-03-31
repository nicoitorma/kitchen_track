import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

class PurchaseProvider extends ChangeNotifier {
  final String _base = AppConfig.apiBase;

  // ── Order list ────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> orders = [];
  bool isLoadingOrders = false;
  String? ordersError;

  // ── Generate items (draft, not yet saved) ─────────────────────────────────
  List<Map<String, dynamic>> generatedItems = [];
  bool isGenerating = false;
  String? generateError;

  // ── Saving ────────────────────────────────────────────────────────────────
  bool isSaving = false;
  String? saveError;

  // ── Fetch orders ──────────────────────────────────────────────────────────

  Future<void> fetchOrders(
    Map<String, String> headers, {
    String? status,
  }) async {
    isLoadingOrders = true;
    ordersError = null;
    notifyListeners();

    try {
      final uri = Uri.parse('$_base/purchase-orders').replace(
        queryParameters: {
          'per_page': '50',
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      final resp = await http.get(
        uri,
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        orders = List<Map<String, dynamic>>.from(list);
      } else {
        ordersError = 'Failed to load (${resp.statusCode})';
      }
    } catch (e) {
      ordersError = 'Network error.';
      debugPrint('[PO] fetchOrders: $e');
    }

    isLoadingOrders = false;
    notifyListeners();
  }

  // ── Suppliers ─────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchSuppliers(
    Map<String, String> headers,
  ) async {
    try {
      final resp = await http.get(
        Uri.parse('$_base/suppliers'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        return List<Map<String, dynamic>>.from(list);
      }
    } catch (e) {
      debugPrint('[PO] fetchSuppliers: $e');
    }
    return [];
  }

  // ── Products (for add-item search) ───────────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchProducts(
    Map<String, String> headers, {
    String search = '',
  }) async {
    try {
      final uri = Uri.parse('$_base/products').replace(
        queryParameters: {
          'per_page': '30',
          if (search.isNotEmpty) 'search': search,
        },
      );
      final resp = await http.get(
        uri,
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        return List<Map<String, dynamic>>.from(list);
      }
    } catch (e) {
      debugPrint('[PO] fetchProducts: $e');
    }
    return [];
  }

  // ── Units ─────────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _cachedUnits = [];

  Future<List<Map<String, dynamic>>> fetchUnits(
    Map<String, String> headers,
  ) async {
    if (_cachedUnits.isNotEmpty) return _cachedUnits;
    try {
      final resp = await http.get(
        Uri.parse('$_base/units'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        _cachedUnits = List<Map<String, dynamic>>.from(list);
        return _cachedUnits;
      }
    } catch (e) {
      debugPrint('[PO] fetchUnits: $e');
    }
    return [];
  }

  // ── Generate draft items from low stock ───────────────────────────────────

  Future<void> generateItems(
    Map<String, String> headers, {
    int? locationId,
  }) async {
    isGenerating = true;
    generateError = null;
    generatedItems = [];
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/purchase-orders/generate'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          // Override the drawer's active location with the explicitly chosen one
          if (locationId != null) 'X-Location-ID': locationId.toString(),
        },
        body: jsonEncode({
          if (locationId != null) 'location_id': locationId,
        }),
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final list = body is List ? body : (body['data'] ?? []);
        generatedItems = List<Map<String, dynamic>>.from(list);
        if (generatedItems.isEmpty) {
          generateError = 'No low-stock products found.';
        }
      } else {
        generateError = 'Failed to generate (${resp.statusCode})';
      }
    } catch (e) {
      generateError = 'Network error.';
      debugPrint('[PO] generateItems: $e');
    }

    isGenerating = false;
    notifyListeners();
  }

  void setItems(List<Map<String, dynamic>> items) {
    generatedItems = items;
    notifyListeners();
  }

  void clearItems() {
    generatedItems = [];
    generateError = null;
    notifyListeners();
  }

  // ── Create / confirm order ─────────────────────────────────────────────────

  Future<bool> createOrder(
    Map<String, String> headers, {
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/purchase-orders'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'notes': notes, 'items': items}),
      );
      isSaving = false;
      if (resp.statusCode == 200 || resp.statusCode == 201) {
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

  // ── Delete order ──────────────────────────────────────────────────────────

  Future<bool> deleteOrder(int orderId, Map<String, String> headers) async {
    try {
      final resp = await http.delete(
        Uri.parse('$_base/purchase-orders/$orderId'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200 || resp.statusCode == 204) {
        orders.removeWhere((o) => o['id']?.toString() == orderId.toString());
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
      notifyListeners();
    } catch (e) {
      debugPrint('[PO] deleteOrder: $e');
    }
    return false;
  }

  // ── Send to suppliers ─────────────────────────────────────────────────────

  Future<String?> sendToSuppliers(
    int orderId,
    Map<String, String> headers, {
    String? notes,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/purchase-orders/$orderId/send'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        }),
      );
      isSaving = false;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode == 200) {
        // Update local order status to 'sent'
        final idx = orders.indexWhere(
          (o) => o['id']?.toString() == orderId.toString(),
        );
        if (idx >= 0) orders[idx] = {...orders[idx], 'status': 'sent'};
        notifyListeners();
        return body['message']?.toString() ?? 'Sent successfully.';
      }
      saveError = body['message']?.toString() ?? 'Failed to send.';
      notifyListeners();
      return null;
    } catch (e) {
      saveError = 'Network error.';
      isSaving = false;
      notifyListeners();
      return null;
    }
  }

  // ── Receive delivery ──────────────────────────────────────────────────────

  Future<String?> receiveDelivery(
    int orderId,
    Map<String, String> headers, {
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/purchase-orders/$orderId/receive'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'notes': notes, 'items': items}),
      );
      isSaving = false;
      final body = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode == 200) {
        // Update order status locally
        final idx = orders.indexWhere(
          (o) => o['id']?.toString() == orderId.toString(),
        );
        if (idx >= 0) {
          orders[idx] = {...orders[idx], 'status': body['status'] ?? 'received'};
        }
        notifyListeners();
        return body['message']?.toString() ?? 'Delivery received.';
      }
      saveError = body['message']?.toString() ?? 'Failed to receive.';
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
