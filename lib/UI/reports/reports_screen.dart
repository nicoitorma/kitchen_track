import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/reports_provider.dart';
import 'package:provider/provider.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    final headers = context.read<AuthProvider>().contextHeaders;
    context.read<ReportsProvider>().fetchAll(headers);
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ReportsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: prov.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => _load(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (prov.error != null) ...[
                      _ErrorBanner(onRetry: _load),
                      const SizedBox(height: 16),
                    ],

                    // ── Inventory Health ──────────────────────────────────────
                    _SectionHeader(title: 'Inventory Health'),
                    const SizedBox(height: 10),
                    _InventoryHealthGrid(prov: prov),
                    const SizedBox(height: 24),

                    // ── Purchase Orders ───────────────────────────────────────
                    _SectionHeader(title: 'Purchase Orders'),
                    const SizedBox(height: 10),
                    _POBreakdown(prov: prov),
                    const SizedBox(height: 24),

                    // ── Suppliers ─────────────────────────────────────────────
                    _SectionHeader(
                      title: 'Suppliers',
                      badge: prov.suppliers.length,
                      badgeColor: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(height: 10),
                    prov.suppliers.isEmpty
                        ? _EmptyCard(label: 'No suppliers found')
                        : _SupplierList(items: prov.suppliers),
                    const SizedBox(height: 24),

                    // ── Low Stock ─────────────────────────────────────────────
                    _SectionHeader(
                      title: 'Low Stock Products',
                      badge: prov.lowStockItems.length,
                      badgeColor: orange,
                    ),
                    const SizedBox(height: 10),
                    prov.lowStockItems.isEmpty
                        ? _EmptyCard(label: 'No low stock items')
                        : _ProductList(
                            items: prov.lowStockItems,
                            accentColor: orange,
                            icon: Icons.warning_amber_rounded,
                          ),
                    const SizedBox(height: 24),

                    // ── Expired ───────────────────────────────────────────────
                    _SectionHeader(
                      title: 'Expired Products',
                      badge: prov.expiredItems.length,
                      badgeColor: red,
                    ),
                    const SizedBox(height: 10),
                    prov.expiredItems.isEmpty
                        ? _EmptyCard(label: 'No expired products')
                        : _ProductList(
                            items: prov.expiredItems,
                            accentColor: red,
                            icon: Icons.cancel_outlined,
                          ),
                    const SizedBox(height: 24),

                    // ── Recent Stock Activity ─────────────────────────────────
                    _SectionHeader(title: 'Recent Stock Activity'),
                    const SizedBox(height: 10),
                    prov.recentActivity.isEmpty
                        ? _EmptyCard(label: 'No recent activity')
                        : _ActivityList(items: prov.recentActivity),
                    const SizedBox(height: 24),

                    // ── Audit Logs ────────────────────────────────────────────
                    _SectionHeader(title: 'Audit Log'),
                    const SizedBox(height: 10),
                    prov.auditLogs.isEmpty
                        ? _EmptyCard(label: 'No audit logs found')
                        : _AuditLogList(items: prov.auditLogs),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }
}

// ── Section header ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final int? badge;
  final Color? badgeColor;

  const _SectionHeader({required this.title, this.badge, this.badgeColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        if (badge != null && badge! > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: (badgeColor ?? Theme.of(context).primaryColor).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$badge',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: badgeColor ?? Theme.of(context).primaryColor,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Inventory health grid ──────────────────────────────────────────────────────

class _InventoryHealthGrid extends StatelessWidget {
  final ReportsProvider prov;
  const _InventoryHealthGrid({required this.prov});

  @override
  Widget build(BuildContext context) {
    final healthyCount = prov.totalProducts != null
        ? (prov.totalProducts! -
                  prov.lowStockItems.length -
                  prov.expiredItems.length)
              .clamp(0, prov.totalProducts!)
        : null;

    final items = [
      _StatData(
        'Total Products',
        prov.totalProducts,
        Icons.inventory_2_outlined,
        Theme.of(context).primaryColor,
      ),
      _StatData(
        'Low Stock',
        prov.lowStockItems.length,
        Icons.warning_amber_rounded,
        orange,
      ),
      _StatData(
        'Expired',
        prov.expiredItems.length,
        Icons.cancel_outlined,
        red,
      ),
      _StatData(
        'Healthy',
        healthyCount,
        Icons.check_circle_outline_rounded,
        Colors.green,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: items.map((d) => _StatCard(data: d)).toList(),
    );
  }
}

class _StatData {
  final String label;
  final int? value;
  final IconData icon;
  final Color color;
  const _StatData(this.label, this.value, this.icon, this.color);
}

class _StatCard extends StatelessWidget {
  final _StatData data;
  const _StatCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, color: data.color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.value != null ? '${data.value}' : '—',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: data.color,
                  ),
                ),
                Text(
                  data.label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── PO Breakdown ──────────────────────────────────────────────────────────────

class _POBreakdown extends StatelessWidget {
  final ReportsProvider prov;
  const _POBreakdown({required this.prov});

  @override
  Widget build(BuildContext context) {
    final total = prov.totalOrders;
    final rows = [
      _PORow('Confirmed', prov.confirmedOrders, Colors.blue, total),
      _PORow('Sent', prov.sentOrders, Colors.purple, total),
      _PORow('Partial', prov.partialOrders, Colors.orange, total),
      _PORow('Received', prov.receivedOrders, Colors.green, total),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Orders',
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              Text(
                '$total',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...rows.map((r) => _POBarRow(row: r)),
        ],
      ),
    );
  }
}

class _PORow {
  final String label;
  final int count;
  final Color color;
  final int total;
  const _PORow(this.label, this.count, this.color, this.total);
  double get fraction => total == 0 ? 0 : count / total;
}

class _POBarRow extends StatelessWidget {
  final _PORow row;
  const _POBarRow({required this.row});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              row.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: row.fraction,
                backgroundColor: Colors.grey.shade100,
                valueColor: AlwaysStoppedAnimation(row.color),
                minHeight: 10,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 28,
            child: Text(
              '${row.count}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: row.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Suppliers list ─────────────────────────────────────────────────────────────

class _SupplierList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _SupplierList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final s = entry.value;
          final name = s['name']?.toString() ?? '—';
          final contact = s['contact_person']?.toString() ?? '';
          final email = s['email']?.toString() ?? '';
          final count = s['products_count']?.toString() ?? '0';
          final isLast = i == items.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.storefront_outlined,
                        color: Theme.of(context).primaryColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          if (contact.isNotEmpty || email.isNotEmpty)
                            Text(
                              [
                                if (contact.isNotEmpty) contact,
                                if (email.isNotEmpty) email,
                              ].join(' · '),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          count,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).primaryColor,
                          ),
                        ),
                        Text(
                          'products',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey[400],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!isLast) const Divider(height: 1, indent: 64, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ── Product list ──────────────────────────────────────────────────────────────
// Handles both flat strings (/reports/* endpoints) and nested objects (/products/* endpoints)

String _extractUnit(dynamic item) {
  final u = item['unit'];
  if (u == null) return '';
  if (u is String) return u;
  if (u is Map) {
    return u['short_name']?.toString() ?? u['unit']?.toString() ?? '';
  }
  return '';
}

String _extractCategory(dynamic item) {
  final c = item['category'];
  if (c == null) return '';
  if (c is String) return c;
  if (c is Map) {
    return c['category_name']?.toString() ?? c['name']?.toString() ?? '';
  }
  return '';
}

class _ProductList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final Color accentColor;
  final IconData icon;

  const _ProductList({
    required this.items,
    required this.accentColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final name = item['name']?.toString() ?? '—';
          final qty = item['qty']?.toString() ?? '?';
          final unit = _extractUnit(item);
          final category = _extractCategory(item);
          final isLast = i == items.length - 1;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(icon, color: accentColor, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          if (category.isNotEmpty)
                            Text(
                              category,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      '$qty $unit'.trim(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast) const Divider(height: 1, indent: 64, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ── Stock activity feed ────────────────────────────────────────────────────────
// Fields from /reports/stock-history: product_name, qty, activity_type, reason, location, user (string), date

class _ActivityList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _ActivityList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final type = item['activity_type']?.toString() ?? '';
          final product = item['product_name']?.toString() ?? '—';
          final qty = item['qty']?.toString() ?? '';
          final unit = item['unit']?.toString() ?? '';
          final user = item['user']?.toString() ?? '';
          final rawDate = item['date']?.toString();
          final date = rawDate != null ? DateTime.tryParse(rawDate) : null;
          final isLast = i == items.length - 1;

          final typeColor = _typeColor(type);
          final typeIcon = _typeIcon(type);

          return Column(
            children: [
              InkWell(
                onTap: () => _showDetail(context, item),
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(14) : Radius.zero,
                  bottom: isLast ? const Radius.circular(14) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: typeColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(typeIcon, color: typeColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              [type, if (user.isNotEmpty) 'by $user'].join(' '),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            [qty, unit].where((s) => s.isNotEmpty).join(' '),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: typeColor,
                            ),
                          ),
                          if (date != null)
                            Text(
                              DateFormat('dd MMM').format(date),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[400],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast) const Divider(height: 1, indent: 64, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }

  void _showDetail(BuildContext context, Map<String, dynamic> item) {
    final type = item['activity_type']?.toString() ?? '';
    final typeColor = _typeColor(type);
    final typeIcon = _typeIcon(type);
    final product = item['product_name']?.toString() ?? '—';
    final qty = item['qty']?.toString() ?? '—';
    final unit = item['unit']?.toString() ?? '';
    final qtyDisplay = [qty, unit].where((s) => s.isNotEmpty).join(' ');
    final user = item['user']?.toString() ?? '';
    final location = item['location']?.toString() ?? '';
    final reason = item['reason']?.toString() ?? '';
    final rawDate = item['date']?.toString();
    final date = rawDate != null ? DateTime.tryParse(rawDate) : null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(ctx).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Header
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(typeIcon, color: typeColor, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        type,
                        style: TextStyle(
                          fontSize: 12,
                          color: typeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    qtyDisplay,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: typeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 16),
            if (user.isNotEmpty)
              _DetailRow(label: 'Performed by', value: user),
            if (location.isNotEmpty)
              _DetailRow(label: 'Location', value: location),
            if (date != null)
              _DetailRow(
                label: 'Date & Time',
                value: DateFormat('MMM dd, yyyy — HH:mm').format(date),
              ),
            if (reason.isNotEmpty)
              _DetailRow(label: 'Reason', value: reason),
          ],
        ),
      ),
    );
  }

  Color _typeColor(String type) {
    final t = type.toLowerCase();
    if (t.contains('receive')) return Colors.green;
    if (t.contains('transfer')) return Colors.blue;
    if (t.contains('request')) return Colors.purple;
    if (t.contains('adjust')) return Colors.orange;
    if (t.contains('expired') || t.contains('discard')) return Colors.red;
    return Colors.grey;
  }

  IconData _typeIcon(String type) {
    final t = type.toLowerCase();
    if (t.contains('receive')) return Icons.move_to_inbox_rounded;
    if (t.contains('transfer')) return Icons.local_shipping_outlined;
    if (t.contains('request')) return Icons.swap_horiz_rounded;
    if (t.contains('adjust')) return Icons.tune_rounded;
    if (t.contains('expired') || t.contains('discard'))
      return Icons.delete_outline_rounded;
    return Icons.history_rounded;
  }
}

// ── Audit log list ─────────────────────────────────────────────────────────────

class _AuditLogList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _AuditLogList({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final log = entry.value;
          final action = log['action']?.toString() ?? '';
          final description = log['description']?.toString() ?? '—';
          final user = log['user']?.toString() ?? '';
          final rawDate = log['date']?.toString();
          final date = rawDate != null ? DateTime.tryParse(rawDate) : null;
          final isLast = i == items.length - 1;

          final actionColor = _actionColor(action);
          final actionIcon = _actionIcon(action);

          return Column(
            children: [
              InkWell(
                onTap: () => _showDetail(context, log),
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(14) : Radius.zero,
                  bottom: isLast ? const Radius.circular(14) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: actionColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(actionIcon, color: actionColor, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              description,
                              style: const TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (user.isNotEmpty)
                              Text(
                                'by $user',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (date != null)
                            Text(
                              DateFormat('dd MMM, HH:mm').format(date),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[400],
                              ),
                            ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: Colors.grey[300],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast) const Divider(height: 1, indent: 64, endIndent: 16),
            ],
          );
        }).toList(),
      ),
    );
  }

  void _showDetail(BuildContext context, Map<String, dynamic> log) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AuditLogDetailSheet(log: log),
    );
  }

  Color _actionColor(String action) {
    final a = action.toLowerCase();
    if (a == 'create') return Colors.green;
    if (a == 'update') return Colors.blue;
    if (a == 'delete') return Colors.red;
    return Colors.grey;
  }

  IconData _actionIcon(String action) {
    final a = action.toLowerCase();
    if (a == 'create') return Icons.add_circle_outline_rounded;
    if (a == 'update') return Icons.edit_outlined;
    if (a == 'delete') return Icons.delete_outline_rounded;
    return Icons.article_outlined;
  }
}

// ── Audit log detail sheet ─────────────────────────────────────────────────────

class _AuditLogDetailSheet extends StatelessWidget {
  final Map<String, dynamic> log;
  const _AuditLogDetailSheet({required this.log});

  Color get _actionColor {
    final a = (log['action']?.toString() ?? '').toLowerCase();
    if (a == 'create') return Colors.green;
    if (a == 'update') return Colors.blue;
    if (a == 'delete') return Colors.red;
    return Colors.grey;
  }

  IconData get _actionIcon {
    final a = (log['action']?.toString() ?? '').toLowerCase();
    if (a == 'create') return Icons.add_circle_outline_rounded;
    if (a == 'update') return Icons.edit_outlined;
    if (a == 'delete') return Icons.delete_outline_rounded;
    return Icons.article_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final action = log['action']?.toString() ?? '—';
    final description = log['description']?.toString() ?? '—';
    final modelType = log['model_type']?.toString() ?? '';
    final modelId = log['model_id']?.toString() ?? '';
    final user = log['user']?.toString() ?? '';
    final rawDate = log['date']?.toString();
    final date = rawDate != null ? DateTime.tryParse(rawDate) : null;
    final changes = log['changes'];

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            // ── Header ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _actionColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_actionIcon, color: _actionColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          action.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _actionColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        Text(
                          description,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            // ── Detail rows ───────────────────────────────────────────────
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.all(20),
                children: [
                  _DetailRow(
                    label: 'Performed by',
                    value: user.isNotEmpty ? user : '—',
                  ),
                  if (date != null)
                    _DetailRow(
                      label: 'Date & Time',
                      value: DateFormat('MMM dd, yyyy — HH:mm').format(date),
                    ),
                  if (modelType.isNotEmpty)
                    _DetailRow(
                      label: 'Record Type',
                      value: modelType.split('\\').last,
                    ),
                  if (modelId.isNotEmpty)
                    _DetailRow(label: 'Record ID', value: '#$modelId'),
                  if (changes != null) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Changes',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ChangesTable(changes: changes),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangesTable extends StatelessWidget {
  final dynamic changes;
  const _ChangesTable({required this.changes});

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> map = {};
    if (changes is Map) {
      map = Map<String, dynamic>.from(changes as Map);
    } else if (changes is String) {
      try {
        final decoded = jsonDecode(changes as String);
        if (decoded is Map) map = Map<String, dynamic>.from(decoded);
      } catch (_) {
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Text(changes.toString(), style: const TextStyle(fontSize: 12)),
        );
      }
    }

    if (map.isEmpty) return const SizedBox.shrink();

    final entries = map.entries.toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: entries.asMap().entries.map((meta) {
          final idx = meta.key;
          final entry = meta.value;
          final field = entry.key;
          final val = entry.value;
          final isLast = idx == entries.length - 1;

          String oldVal = '—';
          String newVal = '—';
          if (val is Map) {
            oldVal = val['old']?.toString() ?? '—';
            newVal = val['new']?.toString() ?? '—';
          } else {
            newVal = val?.toString() ?? '—';
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 90,
                      child: Text(
                        field,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    Expanded(
                      child: val is Map
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _ChangeChip(label: oldVal, isOld: true),
                                const SizedBox(height: 4),
                                _ChangeChip(label: newVal, isOld: false),
                              ],
                            )
                          : Text(newVal, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  color: Colors.grey.shade200,
                  indent: 14,
                  endIndent: 14,
                ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _ChangeChip extends StatelessWidget {
  final String label;
  final bool isOld;
  const _ChangeChip({required this.label, required this.isOld});

  @override
  Widget build(BuildContext context) {
    final color = isOld ? Colors.red : Colors.green;
    final prefix = isOld ? '− ' : '+ ';
    return Row(
      children: [
        Text(
          prefix,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color.withValues(alpha: 0.85),
              decoration: isOld ? TextDecoration.lineThrough : null,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Empty card ────────────────────────────────────────────────────────────────

class _EmptyCard extends StatelessWidget {
  final String label;
  const _EmptyCard({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 13, color: Colors.grey[400]),
      ),
    );
  }
}

// ── Error banner ──────────────────────────────────────────────────────────────

class _ErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade400, size: 18),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Could not load some report data.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Retry', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
