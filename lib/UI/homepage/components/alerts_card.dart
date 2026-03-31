import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';

class AlertsCard extends StatelessWidget {
  final int? lowStockCount;
  final int? expiredCount;
  final VoidCallback? onLowStockTap;
  final VoidCallback? onExpiredTap;

  const AlertsCard({
    super.key,
    this.lowStockCount,
    this.expiredCount,
    this.onLowStockTap,
    this.onExpiredTap,
  });

  bool get _hasAlerts =>
      (lowStockCount != null && lowStockCount! > 0) ||
      (expiredCount != null && expiredCount! > 0);

  bool get _isLoading => lowStockCount == null && expiredCount == null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Alerts & Warnings',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_hasAlerts)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${(lowStockCount ?? 0) + (expiredCount ?? 0)} issues',
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Material(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          elevation: 2,
          shadowColor: Colors.black12,
          child: _isLoading
              ? _buildLoadingState()
              : !_hasAlerts
              ? _buildAllGoodState()
              : _buildAlertList(),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Center(
        child: SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildAllGoodState() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: green,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All good!',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'No stock or expiry issues at the moment.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlertList() {
    final items = <_AlertItem>[];

    if (expiredCount != null && expiredCount! > 0) {
      items.add(_AlertItem(
        icon: Icons.cancel_outlined,
        color: red,
        title: '$expiredCount expired item${expiredCount == 1 ? '' : 's'}',
        subtitle: 'Remove or dispose of expired products immediately.',
        onTap: onExpiredTap,
      ));
    }

    if (lowStockCount != null && lowStockCount! > 0) {
      items.add(_AlertItem(
        icon: Icons.warning_amber_rounded,
        color: orange,
        title: '$lowStockCount low stock item${lowStockCount == 1 ? '' : 's'}',
        subtitle: 'Create a purchase order or stock request.',
        onTap: onLowStockTap,
      ));
    }

    return Column(
      children: items.asMap().entries.map((entry) {
        final isLast = entry.key == items.length - 1;
        return _AlertTile(item: entry.value, showDivider: !isLast);
      }).toList(),
    );
  }
}

class _AlertItem {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _AlertItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });
}

class _AlertTile extends StatelessWidget {
  final _AlertItem item;
  final bool showDivider;

  const _AlertTile({required this.item, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(item.icon, color: item.color, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.onTap != null)
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.grey,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 70, endIndent: 16),
      ],
    );
  }
}
