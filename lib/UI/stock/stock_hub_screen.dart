import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/stock/receive_stock_screen.dart';
import 'package:kitchen_track/UI/stock/request_stock_screen.dart';
import 'package:kitchen_track/UI/stock/transfers_screen.dart';
import 'package:kitchen_track/constants/constants.dart';

class StockHubScreen extends StatelessWidget {
  const StockHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock'),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 8),
          _HubCard(
            icon: Icons.move_to_inbox_rounded,
            color: Colors.green,
            title: 'Receive Stock',
            subtitle: 'Record incoming stock from suppliers or transfers',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ReceiveStockScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            icon: Icons.swap_horiz_rounded,
            color: Theme.of(context).primaryColor,
            title: 'Request Stock',
            subtitle: 'Request items from another location',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RequestStockScreen()),
            ),
          ),
          const SizedBox(height: 12),
          _HubCard(
            icon: Icons.local_shipping_outlined,
            color: orange,
            title: 'Stock Transfers',
            subtitle: 'View and manage inter-location transfer requests',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TransfersScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HubCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey[400],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
