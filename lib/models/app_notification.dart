import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';

enum NotifType { expired, critical, lowStock }

class AppNotification {
  final String id;
  final NotifType type;
  final String title;
  final String body;
  final int? productId;
  bool isRead;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.productId,
    this.isRead = false,
  });

  IconData get icon {
    switch (type) {
      case NotifType.expired:
        return Icons.cancel_outlined;
      case NotifType.critical:
        return Icons.remove_shopping_cart_outlined;
      case NotifType.lowStock:
        return Icons.warning_amber_rounded;
    }
  }

  Color get color {
    switch (type) {
      case NotifType.expired:
        return Colors.red.shade600;
      case NotifType.critical:
        return Colors.deepOrange.shade700;
      case NotifType.lowStock:
        return orange;
    }
  }

  String get typeLabel {
    switch (type) {
      case NotifType.expired:
        return 'Expired';
      case NotifType.critical:
        return 'Out of Stock';
      case NotifType.lowStock:
        return 'Low Stock';
    }
  }
}
