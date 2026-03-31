import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

class ReportsProvider extends ChangeNotifier {
  static const _base = AppConfig.apiBase;

  bool isLoading = false;
  String? error;

  // ── Inventory ─────────────────────────────────────────────────────────────
  int? totalProducts;
  List<Map<String, dynamic>> lowStockItems = [];
  List<Map<String, dynamic>> expiredItems = [];

  // ── Purchase orders ───────────────────────────────────────────────────────
  int confirmedOrders = 0;
  int sentOrders = 0;
  int partialOrders = 0;
  int receivedOrders = 0;

  // ── Stock history ─────────────────────────────────────────────────────────
  List<Map<String, dynamic>> recentActivity = [];

  // ── Suppliers ─────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> suppliers = [];

  // ── Audit logs ────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> auditLogs = [];

  int get pendingOrders => confirmedOrders + sentOrders + partialOrders;
  int get totalOrders =>
      confirmedOrders + sentOrders + partialOrders + receivedOrders;

  Future<void> fetchAll(Map<String, String> headers) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        // [0] inventory snapshot — large page to cover all products for filtering
        _get('$_base/reports/inventory', headers, params: {'per_page': '500'}),
        // [1–4] PO counts by status
        _get('$_base/reports/purchases', headers,
            params: {'status': 'confirmed', 'per_page': '1'}),
        _get('$_base/reports/purchases', headers,
            params: {'status': 'sent', 'per_page': '1'}),
        _get('$_base/reports/purchases', headers,
            params: {'status': 'partially_received', 'per_page': '1'}),
        _get('$_base/reports/purchases', headers,
            params: {'status': 'received', 'per_page': '1'}),
        // [5] recent stock history
        _get('$_base/reports/stock-history', headers,
            params: {'per_page': '20'}),
        // [6] suppliers
        _get('$_base/reports/suppliers', headers, params: {'per_page': '50'}),
        // [7] audit logs
        _get('$_base/reports/logs', headers, params: {'per_page': '20'}),
      ]);

      // ── Inventory ────────────────────────────────────────────────────────
      final invBody = results[0];
      totalProducts = _metaTotal(invBody);
      final invList = _list(invBody);
      final now = DateTime.now();

      // Low stock: status field OR qty <= qty_alert (when alert > 0)
      lowStockItems = invList.where((p) {
        final status = p['status']?.toString().toLowerCase() ?? '';
        if (status == 'low_stock' || status == 'low stock') return true;
        final qty = num.tryParse(p['qty']?.toString() ?? '')?.toDouble();
        final alert =
            num.tryParse(p['qty_alert']?.toString() ?? '')?.toDouble();
        return qty != null && alert != null && alert > 0 && qty <= alert;
      }).toList();

      // Expired: status field OR expiry date in the past
      expiredItems = invList.where((p) {
        final status = p['status']?.toString().toLowerCase() ?? '';
        if (status == 'expired') return true;
        final expiry = p['expiry'] != null
            ? DateTime.tryParse(p['expiry'].toString())
            : null;
        return expiry != null && expiry.isBefore(now);
      }).toList();

      // ── Purchase orders ──────────────────────────────────────────────────
      confirmedOrders = _metaTotal(results[1]) ?? 0;
      sentOrders      = _metaTotal(results[2]) ?? 0;
      partialOrders   = _metaTotal(results[3]) ?? 0;
      receivedOrders  = _metaTotal(results[4]) ?? 0;

      // ── Other sections ───────────────────────────────────────────────────
      recentActivity = _list(results[5]);
      suppliers      = _list(results[6]);
      auditLogs      = _list(results[7]);
    } catch (e) {
      error = 'Could not load report data.';
      debugPrint('[REPORTS] $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<dynamic> _get(
    String url,
    Map<String, String> headers, {
    Map<String, String>? params,
  }) async {
    try {
      final uri = Uri.parse(url).replace(queryParameters: params);
      final resp = await http.get(
          uri, headers: {...headers, 'Accept': 'application/json'});
      debugPrint('[REPORTS] GET $uri → ${resp.statusCode}');
      if (resp.statusCode == 200) return jsonDecode(resp.body);
    } catch (e) {
      debugPrint('[REPORTS] error fetching $url: $e');
    }
    return null;
  }

  /// Reads total from meta.total, nested paginator total, or list length.
  int? _metaTotal(dynamic body) {
    if (body == null) return null;
    if (body is List) return body.length;
    if (body is Map) {
      // Outer meta key (our custom wrapper)
      final meta = body['meta'];
      if (meta is Map && meta['total'] != null) {
        return (meta['total'] as num).toInt();
      }
      // Top-level total (standard Laravel paginator)
      if (body['total'] != null) return (body['total'] as num).toInt();
      // Nested paginator: body['data'] is the paginator Map
      final data = body['data'];
      if (data is Map && data['total'] != null) {
        return (data['total'] as num).toInt();
      }
      if (data is List) return data.length;
    }
    return null;
  }

  List<Map<String, dynamic>> _list(dynamic body) {
    if (body == null) return [];
    if (body is List) return List<Map<String, dynamic>>.from(body);
    if (body is Map) {
      final data = body['data'];
      // Standard format: {"data": [...items...], "total": ...}
      if (data is List) {
        return List<Map<String, dynamic>>.from(data);
      }
      // Laravel paginator nested inside wrapper:
      // {"data": {"current_page":1, "data": [...items...], ...}, "meta": {...}}
      if (data is Map && data['data'] is List) {
        return List<Map<String, dynamic>>.from(data['data'] as List);
      }
    }
    return [];
  }
}
