import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/UI/purchases/purchase_order_screen.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/inventory/create_product_provider.dart';
import 'package:kitchen_track/providers/purchase_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  String _statusFilter = '';

  static const _filters = [
    ('All', ''),
    ('Confirmed', 'confirmed'),
    ('Sent', 'sent'),
    ('Partial', 'partially_received'),
    ('Received', 'received'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    final headers = context.read<AuthProvider>().contextHeaders;
    context.read<PurchaseProvider>().fetchOrders(
      headers,
      status: _statusFilter.isEmpty ? null : _statusFilter,
    );
  }

  void _openCreate() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: context.read<PurchaseProvider>(),
          child: const PurchaseOrderScreen(),
        ),
      ),
    ).then((_) => _load());
  }

  Future<void> _confirmDelete(Map<String, dynamic> order) async {
    final id = int.parse(order['id'].toString());
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete purchase order?'),
        content: Text('Delete PO #$id? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      final headers = context.read<AuthProvider>().contextHeaders;
      final ok = await context.read<PurchaseProvider>().deleteOrder(
        id,
        headers,
      );
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok ? 'Purchase order deleted.' : 'Failed to delete.'),
          backgroundColor: ok ? Colors.green : Colors.red,
        ),
      );
    }
  }

  void _openDetail(Map<String, dynamic> order) {
    final prov = context.read<PurchaseProvider>();
    final auth = context.read<AuthProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: prov),
          ChangeNotifierProvider.value(value: auth),
        ],
        child: _OrderDetailSheet(
          order: order,
          onDeleted: () {
            Navigator.pop(context);
            _load();
          },
          onStatusChanged: _load,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PurchaseProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchases'),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Order'),
      ),
      body: Column(
        children: [
          // ── Status filter chips ──────────────────────────────────────────
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: _filters.map((f) {
                final selected = _statusFilter == f.$2;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(f.$1),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _statusFilter = f.$2);
                      _load();
                    },
                    selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.15),
                    checkmarkColor: Theme.of(context).primaryColor,
                    labelStyle: TextStyle(
                      color: selected ? Theme.of(context).primaryColor : Colors.grey[700],
                      fontWeight: selected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      fontSize: 13,
                    ),
                    side: BorderSide(
                      color: selected ? Theme.of(context).primaryColor : Colors.grey.shade300,
                    ),
                    backgroundColor: Theme.of(context).cardColor,
                  ),
                );
              }).toList(),
            ),
          ),

          // ── List ─────────────────────────────────────────────────────────
          Expanded(child: _buildList(prov)),
        ],
      ),
    );
  }

  Widget _buildList(PurchaseProvider prov) {
    if (prov.isLoadingOrders) {
      return const Center(child: CircularProgressIndicator());
    }
    if (prov.ordersError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(prov.ordersError!, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    if (prov.orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'No purchase orders',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        itemCount: prov.orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _OrderCard(
          order: prov.orders[i],
          onTap: () => _openDetail(prov.orders[i]),
          onDelete: () => _confirmDelete(prov.orders[i]),
        ),
      ),
    );
  }
}

// ── Order card ─────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final Map<String, dynamic> order;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _OrderCard({
    required this.order,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final id = order['id'];
    final status = order['status']?.toString() ?? '';
    final notes = order['notes']?.toString();
    final createdAt = _parseDate(order['created_at']?.toString());
    final items = order['items'] as List? ?? [];
    final color = _statusColor(status);

    return Dismissible(
      key: ValueKey(id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        return await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Delete purchase order?'),
                content: Text('Delete PO #$id? This cannot be undone.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ) ??
            false;
      },
      onDismissed: (_) => onDelete(),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red.shade600,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
      ),
      child: Material(
        color: Theme.of(context).cardColor,
        elevation: 1,
        shadowColor: Colors.black12,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Status dot
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PO #$id',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            '${items.length} item${items.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                          if (createdAt != null) ...[
                            Text(
                              '  ·  ',
                              style: TextStyle(color: Colors.grey[400]),
                            ),
                            Text(
                              DateFormat('dd MMM yyyy').format(createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (notes != null && notes.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          notes,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[400],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.grey[400],
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DateTime? _parseDate(String? s) {
    if (s == null) return null;
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }

  Color _statusColor(String status) => switch (status) {
    'confirmed' => Colors.blue,
    'sent' => Colors.purple,
    'partially_received' => Colors.orange,
    'received' => Colors.green,
    _ => Colors.grey,
  };

  String _statusLabel(String status) => switch (status) {
    'confirmed' => 'Confirmed',
    'sent' => 'Sent',
    'partially_received' => 'Partial',
    'received' => 'Received',
    _ => status,
  };
}

// ── Order detail sheet ─────────────────────────────────────────────────────────

class _OrderDetailSheet extends StatefulWidget {
  final Map<String, dynamic> order;
  final VoidCallback onDeleted;
  final VoidCallback onStatusChanged;

  const _OrderDetailSheet({
    required this.order,
    required this.onDeleted,
    required this.onStatusChanged,
  });

  @override
  State<_OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends State<_OrderDetailSheet> {
  bool _receiving = false;
  final Map<int, TextEditingController> _qtyControllers = {};

  @override
  void initState() {
    super.initState();
    final items = widget.order['items'] as List? ?? [];
    for (final item in items) {
      final id = item['id'] as int;
      final suggested =
          double.tryParse(item['suggested_qty']?.toString() ?? '0') ?? 0;
      final alreadyReceived =
          double.tryParse(item['received_qty']?.toString() ?? '0') ?? 0;
      final remaining = (suggested - alreadyReceived).clamp(0.0, suggested);
      _qtyControllers[id] = TextEditingController(
        text: remaining == remaining.truncateToDouble()
            ? remaining.toInt().toString()
            : remaining.toStringAsFixed(2),
      );
    }
  }

  @override
  void dispose() {
    for (final c in _qtyControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _send() {
    final prov = context.read<PurchaseProvider>();
    final auth = context.read<AuthProvider>();
    final items = widget.order['items'] as List? ?? [];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: prov),
          ChangeNotifierProvider.value(value: auth),
        ],
        child: _EmailPreviewSheet(
          orderId: int.parse(widget.order['id'].toString()),
          items: items,
          notes: widget.order['notes']?.toString(),
          onSent: widget.onStatusChanged,
        ),
      ),
    );
  }

  Future<void> _receive() async {
    final items = widget.order['items'] as List? ?? [];
    if (items.isEmpty) return;
    setState(() => _receiving = true);
  }

  Future<void> _submitReceive() async {
    final messenger = ScaffoldMessenger.of(context);
    final prov = context.read<PurchaseProvider>();
    final auth = context.read<AuthProvider>();
    final headers = auth.contextHeaders;
    final orderId = int.parse(widget.order['id'].toString());
    final allItems = widget.order['items'] as List? ?? [];

    final receiveItems = _qtyControllers.entries
        .where((e) => (double.tryParse(e.value.text) ?? 0) > 0)
        .map(
          (e) => {
            'purchase_order_item_id': e.key,
            'received_qty': double.tryParse(e.value.text) ?? 0.0,
          },
        )
        .toList();

    final msg = await prov.receiveDelivery(
      orderId,
      headers,
      items: receiveItems,
    );
    if (!mounted) return;
    Navigator.pop(context); // close detail sheet

    messenger.showSnackBar(
      SnackBar(
        content: Text(msg ?? prov.saveError ?? 'Failed to receive.'),
        backgroundColor: msg != null ? Colors.green : Colors.red,
      ),
    );

    if (msg != null) {
      widget.onStatusChanged();

      // Find items without product_id that had qty received
      final unlinked = allItems
          .where((raw) {
            final item = raw as Map<String, dynamic>;
            final id = item['id'] as int?;
            if (id == null) return false;
            final productId = item['product_id'];
            final received =
                double.tryParse(_qtyControllers[id]?.text ?? '0') ?? 0;
            return productId == null && received > 0;
          })
          .map((raw) {
            final item = raw as Map<String, dynamic>;
            final id = item['id'] as int;
            return {
              ...item,
              'received_qty':
                  double.tryParse(_qtyControllers[id]?.text ?? '0') ?? 0.0,
            };
          })
          .toList();

      if (unlinked.isNotEmpty && mounted) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => ChangeNotifierProvider(
            create: (_) => CreateProductProvider(),
            child: _AddToInventorySheet(unlinkedItems: unlinked, auth: auth),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PurchaseProvider>();
    final order = widget.order;
    final id = order['id'];
    final status = order['status']?.toString() ?? '';
    final items = order['items'] as List? ?? [];
    final canReceive =
        status == 'confirmed' ||
        status == 'sent' ||
        status == 'partially_received';
    final color = _statusColor(status);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'PO #$id',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // Items list
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            child: _receiving
                ? _buildReceiveForm(items)
                : _buildItemsList(items),
          ),

          const Divider(height: 1),
          const SizedBox(height: 12),

          // Action buttons
          if (_receiving)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _receiving = false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: prov.isSaving ? null : _submitReceive,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        elevation: 0,
                      ),
                      child: prov.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('Confirm Receipt'),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  // PDF export
                  OutlinedButton(
                    onPressed: _exportPdf,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey[700],
                      side: BorderSide(color: Colors.grey.shade300),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      minimumSize: Size.zero,
                    ),
                    child: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: prov.isSaving ? null : _send,
                      icon: const Icon(Icons.send_outlined, size: 16),
                      label: const Text('Send'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).primaryColor,
                        side: BorderSide(color: Theme.of(context).primaryColor),
                      ),
                    ),
                  ),
                  if (canReceive) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: prov.isSaving ? null : _receive,
                        icon: const Icon(Icons.move_to_inbox_rounded, size: 16),
                        label: const Text('Receive'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _buildItemsList(List items) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text('No items.', style: TextStyle(color: Colors.grey)),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final item = items[i] as Map<String, dynamic>;
        final included = item['included'] != false;
        return Opacity(
          opacity: included ? 1.0 : 0.45,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['product_name']?.toString() ?? '—',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (item['supplier_name'] != null)
                        Text(
                          item['supplier_name'].toString(),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '${item['suggested_qty']} ${item['unit_label'] ?? ''}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReceiveForm(List items) {
    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final item = items[i] as Map<String, dynamic>;
        final id = item['id'] as int;
        final unit = item['unit_label']?.toString() ?? '';
        final suggested =
            double.tryParse(item['suggested_qty']?.toString() ?? '0') ?? 0;
        final alreadyReceived =
            double.tryParse(item['received_qty']?.toString() ?? '0') ?? 0;
        final remaining = (suggested - alreadyReceived).clamp(0.0, suggested);
        final isFullyReceived = remaining <= 0;

        return Opacity(
          opacity: isFullyReceived ? 0.5 : 1.0,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['product_name']?.toString() ?? '—',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Ordered: $suggested $unit',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                      if (alreadyReceived > 0)
                        Text(
                          isFullyReceived
                              ? 'Fully received'
                              : 'Received: $alreadyReceived · Remaining: $remaining $unit',
                          style: TextStyle(
                            fontSize: 11,
                            color: isFullyReceived
                                ? Colors.green[600]
                                : Colors.orange[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 90,
                  child: TextFormField(
                    controller: _qtyControllers[id],
                    enabled: !isFullyReceived,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: isFullyReceived ? 'Done' : 'Receive',
                      labelStyle: const TextStyle(fontSize: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _exportPdf() async {
    final order = widget.order;
    final id = order['id'];
    final status = order['status']?.toString() ?? '';
    final items = order['items'] as List? ?? [];
    final notes = order['notes']?.toString();
    final rawDate = order['created_at']?.toString();
    final createdAt = rawDate != null ? DateTime.tryParse(rawDate) : null;

    final auth = context.read<AuthProvider>();
    final restaurantName = auth.establishmentName;
    final restaurantAddress = auth.establishmentAddress;

    final doc = pw.Document();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ── Restaurant / location ────────────────────────────
              if (restaurantName.isNotEmpty) ...[
                pw.Text(
                  restaurantName,
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey800,
                  ),
                ),
                if (restaurantAddress.isNotEmpty)
                  pw.Text(
                    restaurantAddress,
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey600,
                    ),
                  ),
                pw.SizedBox(height: 14),
                pw.Divider(color: PdfColors.grey300),
                pw.SizedBox(height: 14),
              ],

              // ── Header ──────────────────────────────────────────
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Purchase Order',
                        style: pw.TextStyle(
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'PO #$id',
                        style: const pw.TextStyle(
                          fontSize: 14,
                          color: PdfColors.grey600,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: _pdfStatusColor(status),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          _statusLabel(status).toUpperCase(),
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                      if (createdAt != null) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          DateFormat('dd MMM yyyy').format(createdAt),
                          style: const pw.TextStyle(
                            fontSize: 11,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 12),

              // ── Table header ──────────────────────────────────────
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 4,
                    child: pw.Text(
                      'Product',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ),
                  pw.Expanded(
                    flex: 3,
                    child: pw.Text(
                      'Supplier',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ),
                  pw.SizedBox(
                    width: 80,
                    child: pw.Text(
                      'Qty',
                      textAlign: pw.TextAlign.right,
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 6),
              pw.Divider(color: PdfColors.grey400, thickness: 1),

              // ── Items ─────────────────────────────────────────────
              ...items.map((raw) {
                final item = raw as Map<String, dynamic>;
                final qty = item['suggested_qty'];
                final unit = item['unit_label']?.toString() ?? '';
                final supplierName = item['supplier_name']?.toString();
                return pw.Column(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 6),
                      child: pw.Row(
                        children: [
                          pw.Expanded(
                            flex: 4,
                            child: pw.Text(
                              item['product_name']?.toString() ?? '—',
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ),
                          pw.Expanded(
                            flex: 3,
                            child: pw.Text(
                              supplierName ?? 'No supplier',
                              style: pw.TextStyle(
                                fontSize: 11,
                                color: supplierName != null
                                    ? PdfColors.black
                                    : PdfColors.orange700,
                                fontStyle: supplierName != null
                                    ? pw.FontStyle.normal
                                    : pw.FontStyle.italic,
                              ),
                            ),
                          ),
                          pw.SizedBox(
                            width: 80,
                            child: pw.Text(
                              '$qty $unit'.trim(),
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Divider(color: PdfColors.grey200, thickness: 0.5),
                  ],
                );
              }),

              // ── Notes ─────────────────────────────────────────────
              if (notes != null && notes.isNotEmpty) ...[
                pw.SizedBox(height: 16),
                pw.Text(
                  'Notes',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(notes, style: const pw.TextStyle(fontSize: 11)),
              ],

              pw.Spacer(),

              // ── Footer ────────────────────────────────────────────
              pw.Divider(color: PdfColors.grey300),
              pw.Text(
                'Generated on ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
              ),
            ],
          );
        },
      ),
    );

    await Printing.sharePdf(
      bytes: await doc.save(),
      filename: 'PurchaseOrder_$id.pdf',
    );
  }

  PdfColor _pdfStatusColor(String status) => switch (status) {
    'confirmed' => PdfColors.blue700,
    'sent' => PdfColors.purple700,
    'partially_received' => PdfColors.orange700,
    'received' => PdfColors.green700,
    _ => PdfColors.grey600,
  };

  Color _statusColor(String status) => switch (status) {
    'confirmed' => Colors.blue,
    'sent' => Colors.purple,
    'partially_received' => Colors.orange,
    'received' => Colors.green,
    _ => Colors.grey,
  };

  String _statusLabel(String status) => switch (status) {
    'confirmed' => 'Confirmed',
    'sent' => 'Sent',
    'partially_received' => 'Partial',
    'received' => 'Received',
    _ => status,
  };
}

// ── Email preview sheet ────────────────────────────────────────────────────────

class _EmailPreviewSheet extends StatefulWidget {
  final int orderId;
  final List items;
  final String? notes;
  final VoidCallback onSent;

  const _EmailPreviewSheet({
    required this.orderId,
    required this.items,
    this.notes,
    required this.onSent,
  });

  @override
  State<_EmailPreviewSheet> createState() => _EmailPreviewSheetState();
}

class _EmailPreviewSheetState extends State<_EmailPreviewSheet> {
  Map<String, List<Map<String, dynamic>>> get _grouped {
    final result = <String, List<Map<String, dynamic>>>{};
    for (final raw in widget.items) {
      final item = raw as Map<String, dynamic>;
      if (item['included'] == false) continue;
      final supplierId = item['supplier_id'];
      if (supplierId == null) continue;
      final key = item['supplier_name']?.toString() ?? 'Supplier #$supplierId';
      result.putIfAbsent(key, () => []).add(item);
    }
    return result;
  }

  String _buildBody(List<Map<String, dynamic>> items) {
    final lines = items
        .map((item) {
          final qty = (item['suggested_qty'] ?? 0);
          final unit = item['unit_label']?.toString() ?? '';
          final itemNotes = item['notes']?.toString() ?? '';
          return '- ${item['product_name']}: $qty $unit${itemNotes.isNotEmpty ? ' ($itemNotes)' : ''}';
        })
        .join('\n');
    final orderNotes = widget.notes?.trim() ?? '';
    final notesSection = orderNotes.isNotEmpty ? '\n\nNotes: $orderNotes' : '';
    return 'Please be advised of the following purchase order:\n\n$lines$notesSection\n\nKindly confirm availability and expected delivery date.\n\nThank you.';
  }

  Future<void> _confirmSend() async {
    final messenger = ScaffoldMessenger.of(context);
    final prov = context.read<PurchaseProvider>();
    final headers = context.read<AuthProvider>().contextHeaders;
    final msg = await prov.sendToSuppliers(
      widget.orderId,
      headers,
      notes: widget.notes,
    );
    if (!mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg ?? prov.saveError ?? 'Failed to send.'),
        backgroundColor: msg != null ? Colors.green : Colors.red,
      ),
    );
    if (msg != null) widget.onSent();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PurchaseProvider>();
    final grouped = _grouped;
    final hasSuppliers = grouped.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(
              children: [
                const Icon(Icons.email_outlined, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Email Preview',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PO #${widget.orderId}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.purple,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          if (!hasSuppliers)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 36,
                      color: Colors.orange[300],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No product/s have a supplier assigned.\nEmails cannot be sent.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView(
                padding: const EdgeInsets.all(16),
                shrinkWrap: true,
                children: grouped.entries.map((entry) {
                  final supplierName = entry.key;
                  final items = entry.value;
                  final body = _buildBody(items);
                  final now = DateTime.now();
                  final subject =
                      'Purchase Order - ${now.day} ${_monthName(now.month)} ${now.year}';

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(10),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _MetaRow(label: 'To', value: supplierName),
                              const SizedBox(height: 2),
                              _MetaRow(label: 'Subject', value: subject),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            body,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[800],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),

          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: (!hasSuppliers || prov.isSaving)
                        ? null
                        : _confirmSend,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    icon: prov.isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.send_rounded, size: 16),
                    label: Text(
                      prov.isSaving ? 'Sending...' : 'Send to Suppliers',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _monthName(int month) => const [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month];
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            '$label:',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

// ── Add to inventory sheet ─────────────────────────────────────────────────────

class _AddToInventorySheet extends StatefulWidget {
  final List<Map<String, dynamic>> unlinkedItems;
  final AuthProvider auth;

  const _AddToInventorySheet({required this.unlinkedItems, required this.auth});

  @override
  State<_AddToInventorySheet> createState() => _AddToInventorySheetState();
}

class _AddToInventorySheetState extends State<_AddToInventorySheet> {
  late final List<bool> _addToInventory;
  late final List<TextEditingController> _nameControllers;
  late final List<TextEditingController> _qtyControllers;
  late final List<TextEditingController> _qtyAlertControllers;
  late final List<int?> _selectedLocationId;
  late final List<int?> _selectedCategoryId;
  late final List<int?> _selectedStorageId;
  late final List<int?> _selectedUnitId;

  @override
  void initState() {
    super.initState();
    final len = widget.unlinkedItems.length;
    _addToInventory = List.filled(len, true);
    _nameControllers = widget.unlinkedItems
        .map(
          (item) => TextEditingController(
            text: item['product_name']?.toString() ?? '',
          ),
        )
        .toList();
    _qtyControllers = widget.unlinkedItems
        .map(
          (item) => TextEditingController(
            text: (item['received_qty'] ?? 0).toString(),
          ),
        )
        .toList();
    _qtyAlertControllers = List.generate(len, (_) => TextEditingController());
    _selectedLocationId = List.filled(len, null);
    _selectedCategoryId = List.filled(len, null);
    _selectedStorageId = List.filled(len, null);
    _selectedUnitId = List.filled(len, null);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prov = context.read<CreateProductProvider>();
      prov.loadLookups(widget.auth.contextHeaders).then((_) {
        if (!mounted) return;
        final units = context.read<CreateProductProvider>().units;
        setState(() {
          for (int i = 0; i < widget.unlinkedItems.length; i++) {
            final label = widget.unlinkedItems[i]['unit_label']
                ?.toString()
                .toLowerCase();
            if (label == null || label.isEmpty) continue;
            for (final u in units) {
              final name = u['name']?.toString().toLowerCase() ?? '';
              final abbr = u['abbreviation']?.toString().toLowerCase() ?? '';
              if (name == label || abbr == label) {
                _selectedUnitId[i] = int.tryParse(u['id'].toString());
                break;
              }
            }
          }
        });
      });
    });
  }

  @override
  void dispose() {
    for (final c in _nameControllers) {
      c.dispose();
    }
    for (final c in _qtyControllers) {
      c.dispose();
    }
    for (final c in _qtyAlertControllers) {
      c.dispose();
    }

    super.dispose();
  }

  Future<void> _save() async {
    final prov = context.read<CreateProductProvider>();
    final headers = widget.auth.contextHeaders;
    final messenger = ScaffoldMessenger.of(context);

    // Validate
    for (int i = 0; i < widget.unlinkedItems.length; i++) {
      if (!_addToInventory[i]) continue;
      if (_nameControllers[i].text.trim().isEmpty) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Product name cannot be empty.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_selectedLocationId[i] == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Select a location for "${_nameControllers[i].text}".',
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    int successCount = 0;
    int failCount = 0;

    for (int i = 0; i < widget.unlinkedItems.length; i++) {
      if (!_addToInventory[i]) continue;
      final data = <String, dynamic>{
        'name': _nameControllers[i].text.trim(),
        'qty': double.tryParse(_qtyControllers[i].text) ?? 0.0,
        'location_id': _selectedLocationId[i],
        if (_selectedStorageId[i] != null) 'storage_id': _selectedStorageId[i],
        if (_selectedCategoryId[i] != null)
          'category_id': _selectedCategoryId[i],
        if (_selectedUnitId[i] != null) 'unit_id': _selectedUnitId[i],
        if (_qtyAlertControllers[i].text.isNotEmpty)
          'qty_alert': double.tryParse(_qtyAlertControllers[i].text),
      };
      final ok = await prov.save(headers, data);
      if (ok) {
        successCount++;
      } else {
        failCount++;
      }
    }

    if (!mounted) return;
    Navigator.pop(context);
    if (successCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '$successCount product${successCount == 1 ? '' : 's'} added to inventory.',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
    if (failCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '$failCount product${failCount == 1 ? '' : 's'} failed to save.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<CreateProductProvider>();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.symmetric(vertical: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Row(
              children: const [
                Icon(Icons.inventory_2_outlined, size: 20),
                SizedBox(width: 8),
                Text(
                  'Add to Inventory?',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              'These received items are not linked to your inventory.',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ),
          const Divider(height: 1),

          if (prov.isLoadingLookups)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.55,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(16),
                itemCount: widget.unlinkedItems.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _buildItemCard(prov, i),
              ),
            ),

          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Skip'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: prov.isSaving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                    ),
                    child: prov.isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('Save to Inventory'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(CreateProductProvider prov, int i) {
    final item = widget.unlinkedItems[i];
    final isAdding = _addToInventory[i];

    return Container(
      decoration: BoxDecoration(
        color: isAdding ? Colors.blue.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAdding ? Colors.blue.shade200 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Toggle row
          InkWell(
            onTap: () => setState(() => _addToInventory[i] = !isAdding),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['product_name']?.toString() ?? '—',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Received: ${item['received_qty']} ${item['unit_label'] ?? ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: isAdding,
                    onChanged: (v) => setState(() => _addToInventory[i] = v),
                    activeThumbColor: Theme.of(context).primaryColor,
                  ),
                ],
              ),
            ),
          ),

          // Form fields
          if (isAdding) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  // Name
                  TextFormField(
                    controller: _nameControllers[i],
                    decoration: InputDecoration(
                      labelText: 'Product Name *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Qty
                  TextFormField(
                    controller: _qtyControllers[i],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Location (required)
                  DropdownButtonFormField<int>(
                    initialValue: _selectedLocationId[i],
                    decoration: InputDecoration(
                      labelText: 'Location *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    items: prov.locations
                        .map(
                          (l) => DropdownMenuItem<int>(
                            value: int.tryParse(l['id'].toString()),
                            child: Text(l['location']?.toString() ?? ''),
                          ),
                        )
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _selectedLocationId[i] = v),
                  ),
                  const SizedBox(height: 10),

                  // Storage (required)
                  DropdownButtonFormField<int>(
                    initialValue: _selectedStorageId[i],
                    decoration: InputDecoration(
                      labelText: 'Storage *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('— None —'),
                      ),
                      ...prov.storages.map(
                        (c) => DropdownMenuItem<int>(
                          value: int.tryParse(c['id'].toString()),
                          child: Text(c['name']?.toString() ?? ''),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedStorageId[i] = v),
                  ),
                  const SizedBox(height: 10),

                  // Category (optional)
                  DropdownButtonFormField<int>(
                    initialValue: _selectedCategoryId[i],
                    decoration: InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('— None —'),
                      ),
                      ...prov.categories.map(
                        (c) => DropdownMenuItem<int>(
                          value: int.tryParse(c['id'].toString()),
                          child: Text(c['name']?.toString() ?? ''),
                        ),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedCategoryId[i] = v),
                  ),
                  const SizedBox(height: 10),

                  // Unit (optional, pre-matched)
                  DropdownButtonFormField<int>(
                    initialValue: _selectedUnitId[i],
                    decoration: InputDecoration(
                      labelText: 'Unit *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('— None —'),
                      ),
                      ...prov.units.map(
                        (u) => DropdownMenuItem<int>(
                          value: int.tryParse(u['id'].toString()),
                          child: Text(u['unit']?.toString() ?? ''),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _selectedUnitId[i] = v),
                  ),
                  const SizedBox(height: 10),

                  // Low stock alert qty (optional)
                  TextFormField(
                    controller: _qtyAlertControllers[i],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Low Stock Alert Qty *',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
