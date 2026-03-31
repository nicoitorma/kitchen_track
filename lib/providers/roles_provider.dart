import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';

class RolesProvider extends ChangeNotifier {
  // ── Roles ─────────────────────────────────────────────────────────────────
  List<Map<String, dynamic>> roles = [];
  bool isLoading = false;
  String? error;

  // ── Permissions (for the form) ────────────────────────────────────────────
  /// Grouped: { "module": [{ id, name, label }] }
  Map<String, List<Map<String, dynamic>>> permissionsGrouped = {};
  bool isLoadingPermissions = false;

  // ── Save state ────────────────────────────────────────────────────────────
  bool isSaving = false;
  String? saveError;

  // ── Fetch roles ───────────────────────────────────────────────────────────

  Future<void> fetchRoles(Map<String, String> headers) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBase}/roles'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final list = body['data'] ?? body;
        roles = List<Map<String, dynamic>>.from(list);
      } else {
        error = 'Failed to load roles (${response.statusCode})';
      }
    } catch (e) {
      error = 'Network error. Check your connection.';
      debugPrint('[ROLES] fetchRoles error: $e');
    }

    isLoading = false;
    notifyListeners();
  }

  // ── Fetch permissions ─────────────────────────────────────────────────────

  Future<void> fetchPermissions(Map<String, String> headers) async {
    if (permissionsGrouped.isNotEmpty) return; // already loaded
    isLoadingPermissions = true;
    notifyListeners();

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.apiBase}/permissions'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final raw = body['data'] as Map<String, dynamic>;
        permissionsGrouped = raw.map(
          (group, perms) => MapEntry(
            group,
            List<Map<String, dynamic>>.from(perms),
          ),
        );
      }
    } catch (e) {
      debugPrint('[ROLES] fetchPermissions error: $e');
    }

    isLoadingPermissions = false;
    notifyListeners();
  }

  // ── Create ────────────────────────────────────────────────────────────────

  Future<bool> createRole(
    Map<String, String> headers, {
    required String name,
    required bool status,
    required List<int> permissionIds,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBase}/roles'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'role': name,
          'status': status,
          'permissions': permissionIds,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[ROLES] createRole error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Update ────────────────────────────────────────────────────────────────

  Future<bool> updateRole(
    int id,
    Map<String, String> headers, {
    required String name,
    required bool status,
    required List<int> permissionIds,
  }) async {
    isSaving = true;
    saveError = null;
    notifyListeners();

    try {
      final response = await http.put(
        Uri.parse('${AppConfig.apiBase}/roles/$id'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'role': name,
          'status': status,
          'permissions': permissionIds,
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        isSaving = false;
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
    } catch (e) {
      saveError = 'Network error. Please try again.';
      debugPrint('[ROLES] updateRole error: $e');
    }

    isSaving = false;
    notifyListeners();
    return false;
  }

  // ── Delete ────────────────────────────────────────────────────────────────

  Future<bool> deleteRole(int id, Map<String, String> headers) async {
    try {
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBase}/roles/$id'),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        roles.removeWhere((r) => r['id'].toString() == id.toString());
        notifyListeners();
        return true;
      }
      saveError = _parseError(response.body);
      notifyListeners();
    } catch (e) {
      saveError = 'Network error. Please try again.';
      notifyListeners();
      debugPrint('[ROLES] deleteRole error: $e');
    }
    return false;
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
