import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';

class QuickActionsRow extends StatelessWidget {
  final List<_QuickAction> actions;

  const QuickActionsRow({super.key, required this.actions});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 100,
      child: Row(
        children: [
          for (int i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: _QuickActionTile(action: actions[i])),
          ],
        ],
      ),
    );
  }
}

class _QuickAction {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
}

class _QuickActionTile extends StatelessWidget {
  final _QuickAction action;
  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: action.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(action.icon, color: action.color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                action.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).textTheme.bodyMedium?.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Public factory so dashboard.dart can build actions cleanly
QuickActionsRow buildQuickActions({
  required VoidCallback onReceive,
  required VoidCallback onRequest,
  required VoidCallback onTransfer,
}) {
  return QuickActionsRow(
    actions: [
      _QuickAction(
        label: 'Receive',
        icon: Icons.move_to_inbox_rounded,
        color: green,
        onTap: onReceive,
      ),
      _QuickAction(
        label: 'Request',
        icon: Icons.swap_horiz_rounded,
        color: purple,
        onTap: onRequest,
      ),
      _QuickAction(
        label: 'Stock Transfer',
        icon: Icons.compare_arrows_rounded,
        color: orange,
        onTap: onTransfer,
      ),
    ],
  );
}
