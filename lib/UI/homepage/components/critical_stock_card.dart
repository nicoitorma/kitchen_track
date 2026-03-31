import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class CriticalStockCard extends StatelessWidget {
  final int? count;
  final VoidCallback? onTap;

  const CriticalStockCard({super.key, this.count, this.onTap});

  @override
  Widget build(BuildContext context) {
    // Hide the banner entirely when there are no low-stock items
    if (count != null && count == 0) return const SizedBox.shrink();

    return Material(
      elevation: 3,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border(
                left: BorderSide(color: Colors.red.shade700, width: 5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade700,
                    size: 36,
                  ),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CRITICAL STOCK LEVEL',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Colors.red[900],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count == null
                              ? 'Checking stock levels…'
                              : '$count item${count == 1 ? '' : 's'} need immediate reorder',
                          style: TextStyle(
                            color: Colors.red.shade600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    color: Colors.red.shade700,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
