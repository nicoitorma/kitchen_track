import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/notifications/notifications_screen.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/constants/responsive.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/dashboard_provider.dart';
import 'package:kitchen_track/providers/notification_provider.dart';
import 'package:provider/provider.dart';

class CustomAppbar extends StatelessWidget {
  const CustomAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    final auth      = context.watch<AuthProvider>();
    final dashboard = context.watch<DashboardProvider>();
    final notifs    = context.watch<NotificationProvider>();

    return Row(
      children: [
        if (!Responsive.isDesktop(context))
          IconButton(
            onPressed: Scaffold.hasDrawer(context)
                ? () => Scaffold.of(context).openDrawer()
                : null,
            icon: Icon(Icons.menu,
                color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.7)),
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                auth.establishmentName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  const Icon(Icons.location_pin, size: 13, color: grey),
                  const SizedBox(width: 4),
                  Text(
                    auth.locationName.isNotEmpty
                        ? auth.locationName
                        : 'All locations',
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                  const SizedBox(width: 4),
                  Text('|', style: const TextStyle(fontSize: 12, color: grey)),
                  const SizedBox(width: 4),
                  const Icon(Icons.grid_view_rounded, size: 13, color: grey),
                  const SizedBox(width: 4),
                  Text(
                    auth.sectionName,
                    style: const TextStyle(fontSize: 12, color: grey),
                  ),
                ],
              ),
            ],
          ),
        ),
        // ── Bell icon ──────────────────────────────────────────────────
        _BellButton(unreadCount: notifs.unreadCount),
        // ── Refresh ───────────────────────────────────────────────────
        IconButton(
          tooltip: 'Refresh',
          onPressed: dashboard.isLoading
              ? null
              : () => context.read<DashboardProvider>().fetchAll(
                  auth.contextHeaders,
                ),
          icon: dashboard.isLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, color: grey),
        ),
      ],
    );
  }
}

class _BellButton extends StatelessWidget {
  final int unreadCount;
  const _BellButton({required this.unreadCount});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_outlined, color: grey),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NotificationsScreen(),
            ),
          ),
        ),
        if (unreadCount > 0)
          Positioned(
            top: 6,
            right: 6,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Text(
                unreadCount > 99 ? '99+' : '$unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
