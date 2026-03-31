import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/app_notification.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/services/local_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationProvider extends ChangeNotifier {
  static const _kReadIds          = 'notif_read_ids';
  static const _kLastExpiredCount  = 'notif_last_expired_count';
  static const _kLastCriticalCount = 'notif_last_critical_count';
  static const _kLastLowCount      = 'notif_last_low_count';
  static const _base               = AppConfig.apiBase;

  List<AppNotification> notifications = [];
  bool isLoading = false;
  String? error;

  Set<String> _readIds = {};

  int get unreadCount =>
      notifications.where((n) => !n.isRead).length;

  NotificationProvider() {
    _loadReadIds();
  }

  // ── Fetch ──────────────────────────────────────────────────────────────────

  Future<void> fetchNotifications(Map<String, String> headers) async {
    isLoading = true;
    error = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _fetchProducts('$_base/products/expired', headers),
        _fetchProducts('$_base/products/low-stocks', headers),
      ]);

      final expired  = results[0];
      final lowStock = results[1];

      final built = <AppNotification>[];

      for (final p in expired) {
        built.add(AppNotification(
          id:        'expired_${p.id}',
          type:      NotifType.expired,
          title:     p.name,
          body:      p.expiry != null
              ? 'Expired on ${_fmt(p.expiry!)}'
              : 'This product has expired.',
          productId: p.id,
          isRead:    _readIds.contains('expired_${p.id}'),
        ));
      }

      for (final p in lowStock) {
        if (p.isCritical) {
          built.add(AppNotification(
            id:        'critical_${p.id}',
            type:      NotifType.critical,
            title:     p.name,
            body:      'Completely out of stock (qty: 0).',
            productId: p.id,
            isRead:    _readIds.contains('critical_${p.id}'),
          ));
        } else {
          built.add(AppNotification(
            id:        'low_${p.id}',
            type:      NotifType.lowStock,
            title:     p.name,
            body:      'Stock at ${p.qty.toStringAsFixed(p.qty % 1 == 0 ? 0 : 1)}'
                       ' — below alert level of ${p.qtyAlert.toStringAsFixed(p.qtyAlert % 1 == 0 ? 0 : 1)}.',
            productId: p.id,
            isRead:    _readIds.contains('low_${p.id}'),
          ));
        }
      }

      // Sort: unread first, then by type severity
      built.sort((a, b) {
        if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
        return _typePriority(a.type).compareTo(_typePriority(b.type));
      });

      notifications = built;

      // ── Fire OS notifications for new issues ──────────────────────────
      await _maybeFireOsNotifications(
        expiredCount:  expired.length,
        criticalCount: lowStock.where((p) => p.isCritical).length,
        lowCount:      lowStock.where((p) => !p.isCritical).length,
      );
    } catch (e) {
      error = 'Failed to load notifications.';
      debugPrint('[NOTIF] $e');
    }

    isLoading = false;
    notifyListeners();
  }

  // ── Read state ─────────────────────────────────────────────────────────────

  Future<void> markRead(String id) async {
    _readIds.add(id);
    final n = notifications.firstWhere((n) => n.id == id, orElse: () =>
        AppNotification(id: id, type: NotifType.lowStock, title: '', body: ''));
    n.isRead = true;
    notifyListeners();
    await _persistReadIds();
  }

  Future<void> markAllRead() async {
    for (final n in notifications) {
      n.isRead = true;
      _readIds.add(n.id);
    }
    notifyListeners();
    await _persistReadIds();
  }

  Future<void> clearAll() async {
    notifications.clear();
    _readIds.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kReadIds);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Future<void> _loadReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_kReadIds) ?? [];
    _readIds = raw.toSet();
  }

  /// Fires (or updates) OS-level notifications whenever a count is higher
  /// than the last recorded count. This prevents re-notifying on every refresh
  /// when nothing has changed.
  Future<void> _maybeFireOsNotifications({
    required int expiredCount,
    required int criticalCount,
    required int lowCount,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final lastExpired  = prefs.getInt(_kLastExpiredCount)  ?? 0;
    final lastCritical = prefs.getInt(_kLastCriticalCount) ?? 0;
    final lastLow      = prefs.getInt(_kLastLowCount)      ?? 0;

    if (expiredCount > lastExpired) {
      await LocalNotificationService.show(
        id:    LocalNotificationService.idExpired,
        title: '🚫 $expiredCount Expired Product${expiredCount == 1 ? '' : 's'}',
        body:  expiredCount == 1
            ? '1 product has expired and needs immediate attention.'
            : '$expiredCount products have expired and need immediate attention.',
      );
    } else if (expiredCount == 0) {
      await LocalNotificationService.cancel(LocalNotificationService.idExpired);
    }

    if (criticalCount > lastCritical) {
      await LocalNotificationService.show(
        id:    LocalNotificationService.idCritical,
        title: '📦 $criticalCount Item${criticalCount == 1 ? '' : 's'} Out of Stock',
        body:  criticalCount == 1
            ? '1 item has run out of stock completely.'
            : '$criticalCount items have run out of stock completely.',
      );
    } else if (criticalCount == 0) {
      await LocalNotificationService.cancel(LocalNotificationService.idCritical);
    }

    if (lowCount > lastLow) {
      await LocalNotificationService.show(
        id:    LocalNotificationService.idLowStock,
        title: '⚠️ $lowCount Low Stock Item${lowCount == 1 ? '' : 's'}',
        body:  lowCount == 1
            ? '1 item is running low and may need restocking soon.'
            : '$lowCount items are running low and may need restocking soon.',
      );
    } else if (lowCount == 0) {
      await LocalNotificationService.cancel(LocalNotificationService.idLowStock);
    }

    // Persist the latest counts so future fetches can compare
    await prefs.setInt(_kLastExpiredCount,  expiredCount);
    await prefs.setInt(_kLastCriticalCount, criticalCount);
    await prefs.setInt(_kLastLowCount,      lowCount);
  }

  Future<void> _persistReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kReadIds, _readIds.toList());
  }

  Future<List<Product>> _fetchProducts(
      String url, Map<String, String> headers) async {
    try {
      final resp = await http.get(
        Uri.parse(url).replace(queryParameters: {'per_page': '200'}),
        headers: {...headers, 'Accept': 'application/json'},
      );
      if (resp.statusCode == 200) {
        final body = jsonDecode(resp.body);
        final List raw =
            body is List ? body : (body['data'] as List? ?? []);
        return raw
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[NOTIF] fetch $url: $e');
    }
    return [];
  }

  int _typePriority(NotifType t) {
    switch (t) {
      case NotifType.expired:  return 0;
      case NotifType.critical: return 1;
      case NotifType.lowStock: return 2;
    }
  }

  String _fmt(DateTime dt) {
    final months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }
}
