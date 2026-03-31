import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

class ManageProvider extends ChangeNotifier {
  List<Map<String, dynamic>> items = [];
  bool isLoading = false;
  String? error;
  bool isSaving = false;
  String? saveError;

  Future<void> fetchItems(
    String endpoint,
    Map<String, String> headers,
  ) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBase}/$endpoint'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final list = body is List ? body : (body['data'] ?? []);
        items = List<Map<String, dynamic>>.from(list);
      } else {
        error = 'Failed to load (${response.statusCode})';
      }
    } catch (e) {
      error = 'Network error. Check your connection.';
      debugPrint('[MANAGE] fetchItems error: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<bool> create(
    String endpoint,
    Map<String, String> headers,
    Map<String, dynamic> data,
  ) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBase}/$endpoint'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(data),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[MANAGE] create error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  Future<bool> update(
    String endpoint,
    int id,
    Map<String, String> headers,
    Map<String, dynamic> data,
  ) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBase}/$endpoint/$id'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(data),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[MANAGE] update error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  /// Returns product names that reference this item via [fkField]==[id].
  /// Returns an empty list on network error (fail-open so delete still works).
  Future<List<String>> fetchProductsUsing(
    String fkField,
    int id,
    Map<String, String> headers,
  ) async {
    try {
      final uri = Uri.parse(
        '${AppConfig.apiBase}/products',
      ).replace(queryParameters: {fkField: id.toString(), 'per_page': '100'});
      final response = await http.get(
        uri,
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final list = body is List ? body : (body['data'] ?? []);
        return List<Map<String, dynamic>>.from(list)
            .map((p) => p['name']?.toString() ?? '')
            .where((n) => n.isNotEmpty)
            .toList();
      }
    } catch (e) {
      debugPrint('[MANAGE] fetchProductsUsing error: $e');
    }
    return [];
  }

  Future<bool> delete(
    String endpoint,
    int id,
    Map<String, String> headers,
  ) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBase}/$endpoint/$id'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        items.removeWhere((i) => i['id'].toString() == id.toString());
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
      notifyListeners();
    } catch (e) {
      saveError = 'Network error. Please try again.';
      notifyListeners();
      debugPrint('[MANAGE] delete error: $e');
    }
    return false;
  }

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
