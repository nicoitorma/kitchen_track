import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/models/product_model.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final p = product;
    final color = p.statusColor;

    return Dismissible(
      key: ValueKey(p.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Delete product?'),
                content: Text(
                  'Are you sure you want to delete "${p.name}"? This cannot be undone.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => onDelete?.call(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade600,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Theme.of(context).cardColor,
          elevation: 2,
          shadowColor: Colors.black12,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Colored left border
                    Container(width: 5, color: color),

                    // Content
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Left — name, meta
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Name
                                  Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),

                                  // UID
                                  if (p.uid != null)
                                    Text(
                                      'UID: ${p.uid}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey[500],
                                        fontFamily: 'monospace',
                                      ),
                                    ),

                                  const SizedBox(height: 4),

                                  // Category + Location chips
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: [
                                      if (p.categoryName != null)
                                        _Chip(
                                          icon: Icons.category_outlined,
                                          label: p.categoryName!,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      if (p.locationName != null)
                                        _Chip(
                                          icon: Icons.location_on_outlined,
                                          label: p.locationName!,
                                          color: Colors.grey,
                                        ),
                                      if (p.storageName != null)
                                        _Chip(
                                          icon: Icons.shelves,
                                          label: p.storageName!,
                                          color: Colors.blueGrey,
                                        ),
                                    ],
                                  ),

                                  // Expiry
                                  if (p.expiry != null) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.event_outlined,
                                          size: 12,
                                          color: p.isExpired
                                              ? Colors.red
                                              : Colors.grey[500],
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Exp: ${DateFormat('dd MMM yyyy').format(p.expiry!)}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: p.isExpired
                                                ? Colors.red
                                                : Colors.grey[500],
                                            fontWeight: p.isExpired
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            const SizedBox(width: 12),

                            // Right — qty + status
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                // Qty
                                RichText(
                                  text: TextSpan(
                                    children: [
                                      TextSpan(
                                        text: _formatQty(p.qty),
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w800,
                                          color: color,
                                        ),
                                      ),
                                      if (p.unitName != null)
                                        TextSpan(
                                          text: ' ${p.unitName}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: color.withValues(alpha: 0.8),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),

                                // Status badge
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    p.statusLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: color,
                                    ),
                                  ),
                                ),

                                // Alert threshold hint
                                if (!p.isHealthy && p.qtyAlert > 0) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Alert at ${_formatQty(p.qtyAlert)}',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[400],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ), // Material
    ); // Dismissible
  }

  String _formatQty(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Chip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: color.withValues(alpha: 0.7)),
        const SizedBox(width: 3),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: color.withValues(alpha: 0.9)),
        ),
      ],
    );
  }
}
