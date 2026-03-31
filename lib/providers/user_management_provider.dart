import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

class UserManagementProvider extends ChangeNotifier {
  static const _base = AppConfig.apiBase;

  List<Map<String, dynamic>> users = [];
  List<Map<String, dynamic>> roles = [];
  List<Map<String, dynamic>> locations = [];
  List<Map<String, dynamic>> sections = [];

  bool isLoading = false;
  String? error;
  bool isSaving = false;
  String? saveError;

  // ── Fetch ──────────────────────────────────────────────────────────────────

  Future<void> fetchAll(Map<String, String> headers) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _get('$_base/users', headers),
        _get('$_base/roles', headers),
        _get('$_base/locations', headers),
        _get('$_base/sections', headers),
      ]);

      users     = _list(results[0]);
      roles     = _list(results[1]);
      locations = _list(results[2]);
      sections  = _list(results[3]);
    } catch (e) {
      error = 'Failed to load users.';
      debugPrint('[USERS] $e');
    }

    isLoading = false;
    notifyListeners();
  }

  Future<void> refreshUsers(Map<String, String> headers) async {
    try {
      final body = await _get('$_base/users', headers);
      users = _list(body);
      notifyListeners();
    } catch (_) {}
  }

  // ── Add user via invitation code ───────────────────────────────────────────

  Future<bool> addUser(
    Map<String, String> headers, {
    required String invCode,
    required int roleId,
    List<int> locationIds = const [],
    List<int> sectionIds = const [],
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final resp = await http.post(
        Uri.parse('$_base/users'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'inv_code':     invCode.trim(),
          'role_id':      roleId,
          if (locationIds.isNotEmpty) 'location_ids': locationIds,
          if (sectionIds.isNotEmpty)  'section_ids':  sectionIds,
        }),
      );

      if (resp.statusCode == 201 || resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final newUser = data['data'] as Map<String, dynamic>?;
        if (newUser != null) users.add(newUser);
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[USERS] addUser: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Update user ─────────────────────────────────────────────────────────────

  Future<bool> updateUser(
    Map<String, String> headers,
    int userId, {
    int? roleId,
    required List<int> locationIds,
    required List<int> sectionIds,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final body = <String, dynamic>{
        'location_ids': locationIds,
        'section_ids':  sectionIds,
        if (roleId != null) 'role_id': roleId,
      };

      final resp = await http.put(
        Uri.parse('$_base/users/$userId'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final updated = data['data'] as Map<String, dynamic>?;
        if (updated != null) {
          final idx = users.indexWhere((u) => u['id'].toString() == userId.toString());
          if (idx != -1) users[idx] = updated;
        }
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[USERS] updateUser: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Delete user ─────────────────────────────────────────────────────────────

  Future<bool> deleteUser(Map<String, String> headers, int userId) async {
    try {
      final resp = await http.delete(
        Uri.parse('$_base/users/$userId'),
        headers: {...headers, 'Accept': 'application/json'},
      );

      if (resp.statusCode == 200 || resp.statusCode == 204) {
        users.removeWhere((u) => u['id'].toString() == userId.toString());
        notifyListeners();
        return true;
      }
      saveError = _parseError(resp.body);
      notifyListeners();
    } catch (e) {
      saveError = 'Network error.';
      notifyListeners();
      debugPrint('[USERS] deleteUser: $e');
    }
    return false;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<dynamic> _get(String url, Map<String, String> headers) async {
    final resp = await http.get(
      Uri.parse(url),
      headers: {...headers, 'Accept': 'application/json'},
    );
    if (resp.statusCode == 200) return jsonDecode(resp.body);
    return null;
  }

  List<Map<String, dynamic>> _list(dynamic body) {
    if (body == null) return [];
    if (body is List) return body.whereType<Map<String, dynamic>>().toList();
    if (body is Map) {
      final data = body['data'];
      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      }
      // Nested: {"data": <paginator>, "meta": {...}}
      if (data is Map && data['data'] is List) {
        return (data['data'] as List)
            .whereType<Map<String, dynamic>>()
            .toList();
      }
    }
    return [];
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
