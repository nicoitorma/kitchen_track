import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

const _baseUrl = AppConfig.apiBase;

class DashboardProvider extends ChangeNotifier {
  bool isLoading = false;
  String? error;

  int? totalProducts;
  int? lowStockCount;
  int? expiredCount;
  int? pendingOrdersCount;

  Future<void> fetchAll(Map<String, String> headers) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final pendingStatuses = ['confirmed', 'sent', 'partially_received'];

      final results = await Future.wait([
        _fetchCount('$_baseUrl/products', headers, useTotal: true),
        _fetchCount('$_baseUrl/products/low-stocks', headers),
        _fetchCount('$_baseUrl/products/expired', headers),
        ...pendingStatuses.map(
          (s) => _fetchCount(
            '$_baseUrl/purchase-orders',
            headers,
            useTotal: true,
            queryParams: {'status': s, 'per_page': '1'},
          ),
        ),
      ]);

      totalProducts = results[0];
      lowStockCount = results[1];
      expiredCount = results[2];
      pendingOrdersCount = results[3] + results[4] + results[5];
    } catch (e) {
      error = e.toString();
      debugPrint('[DASHBOARD] Error: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<int> _fetchCount(
    String url,
    Map<String, String> headers, {
    bool useTotal = false,
    Map<String, String>? queryParams,
  }) async {
    try {
      final uri = Uri.parse(url).replace(queryParameters: queryParams);
      final response = await http.get(uri, headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Laravel pagination: { "total": 123, "data": [...] }
        if (useTotal && data is Map && data['total'] != null) {
          return (data['total'] as num).toInt();
        }
        // Plain array
        if (data is List) return data.length;
        // Wrapped array { "data": [...] }
        if (data is Map && data['data'] is List) {
          return (data['data'] as List).length;
        }
      }
    } catch (_) {}
    return 0;
  }
}
