import 'dart:convert';

import 'package:flutter/material.dart';

class Product {
  final int id;
  final String name;
  final String? uid;
  final String? description;
  final String? barcode;
  final String? qrIdentifier;
  final double qty;
  final double qtyAlert;
  final DateTime? expiry;
  final DateTime? defrostDate;
  final DateTime? frozenDate;
  final int status;
  final String? preparedBy;
  final String? addedBy;

  // Resolved relationship names (from eager-loaded relations)
  final String? categoryName;
  final String? unitName;
  final String? storageName;
  final String? locationName;
  final String? supplierName;

  // Relationship IDs (needed for PUT updates)
  final int? categoryId;
  final int? unitId;
  final int? storageId;
  final int? locationId;
  final int? supplierId;

  // Photos stored in Supabase
  final List<String> imageUrls;

  Product({
    required this.id,
    required this.name,
    this.uid,
    this.description,
    this.barcode,
    this.qrIdentifier,
    required this.qty,
    required this.qtyAlert,
    this.expiry,
    this.defrostDate,
    this.frozenDate,
    required this.status,
    this.preparedBy,
    this.addedBy,
    this.categoryName,
    this.unitName,
    this.storageName,
    this.locationName,
    this.supplierName,
    this.categoryId,
    this.unitId,
    this.storageId,
    this.locationId,
    this.supplierId,
    this.imageUrls = const [],
  });

  factory Product.fromJson(Map<String, dynamic> j) {
    return Product(
      id: _toInt(j['id']),
      name: j['name']?.toString() ?? '',
      uid: j['uid']?.toString(),
      description: j['description']?.toString(),
      barcode: j['barcode']?.toString(),
      qrIdentifier: j['qr_identifier']?.toString(),
      qty: _toDouble(j['qty']),
      qtyAlert: _toDouble(j['qty_alert']),
      expiry: j['expiry'] != null ? DateTime.tryParse(j['expiry']) : null,
      defrostDate: j['defrost_date'] != null
          ? DateTime.tryParse(j['defrost_date'])
          : null,
      frozenDate: j['frozen_date'] != null
          ? DateTime.tryParse(j['frozen_date'])
          : null,
      status: _toInt(j['status'], fallback: 1),

      // Eager-loaded relationship names
      categoryName: _resolveName(j['category'], 'name'),
      unitName: _resolveName(j['unit'] ?? j['units'], 'short_name') ??
          _resolveName(j['unit'] ?? j['units'], 'unit') ??
          _resolveName(j['unit'] ?? j['units'], 'name'),
      storageName: _resolveName(j['storage'], 'name'),
      locationName: _resolveName(j['location'], 'location') ??
          _resolveName(j['location'], 'name'),
      supplierName: _resolveName(j['supplier'], 'name'),

      // Relationship IDs — prefer flat FK, fall back to nested object id
      categoryId: _toInt(j['category_id'] ?? j['category']?['id'], fallback: 0)
          .let((v) => v == 0 ? null : v),
      unitId: _toInt(
              j['unit_id'] ??
                  j['unit']?['id'] ??
                  j['units']?['id'],
              fallback: 0)
          .let((v) => v == 0 ? null : v),
      storageId: _toInt(j['storage_id'] ?? j['storage']?['id'], fallback: 0)
          .let((v) => v == 0 ? null : v),
      locationId: _toInt(j['location_id'] ?? j['location']?['id'], fallback: 0)
          .let((v) => v == 0 ? null : v),
      supplierId: _toInt(j['supplier_id'] ?? j['supplier']?['id'], fallback: 0)
          .let((v) => v == 0 ? null : v),

      preparedBy: j['prepared_by']?.toString(),
      addedBy: _resolveAddedBy(j['added_by']),
      imageUrls: _parseImageUrls(j['images'] ?? j['image_urls']),
    );
  }

  static int _toInt(dynamic v, {int fallback = 0}) {
    if (v == null) return fallback;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? fallback;
  }

  static double _toDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  static List<String> _parseImageUrls(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) {
      return raw
          .map((item) {
            // Polymorphic Image model: {"id":1,"url":"...","path":"..."}
            if (item is Map) return item['url']?.toString();
            // Plain string list (legacy / image_urls column)
            if (item is String) return item;
            return null;
          })
          .whereType<String>()
          .where((s) => s.isNotEmpty)
          .toList();
    }
    // Laravel sometimes returns array casts as a JSON-encoded string
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return _parseImageUrls(decoded);
      } catch (_) {}
    }
    return [];
  }

  static String? _resolveName(dynamic relation, String field) {
    if (relation == null) return null;
    if (relation is Map) return relation[field]?.toString();
    return null;
  }

  /// Handles `added_by` which can be:
  /// - A Map `{"id": 1, "name": "John"}` when user relation is loaded
  /// - A plain String (fallback column value)
  static String? _resolveAddedBy(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) return raw['name']?.toString();
    return raw.toString();
  }

  // ── Status helpers ──────────────────────────────────────────────────────

  bool get isExpired =>
      expiry != null && expiry!.isBefore(DateTime.now());

  bool get isCritical => qty <= 0;

  bool get isLow => qty > 0 && qty <= qtyAlert;

  bool get isHealthy => qty > qtyAlert;

  StockStatus get stockStatus {
    if (isExpired) return StockStatus.expired;
    if (isCritical) return StockStatus.critical;
    if (isLow) return StockStatus.low;
    return StockStatus.healthy;
  }

  Color get statusColor {
    switch (stockStatus) {
      case StockStatus.expired:
        return Colors.purple.shade700;
      case StockStatus.critical:
        return Colors.red.shade700;
      case StockStatus.low:
        return Colors.orange.shade700;
      case StockStatus.healthy:
        return Colors.green.shade600;
    }
  }

  String get statusLabel {
    switch (stockStatus) {
      case StockStatus.expired:
        return 'Expired';
      case StockStatus.critical:
        return 'Critical';
      case StockStatus.low:
        return 'Low';
      case StockStatus.healthy:
        return 'Healthy';
    }
  }
}

enum StockStatus { expired, critical, low, healthy }

extension _Let<T> on T {
  R let<R>(R Function(T) block) => block(this);
}
