import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/UI/homepage/components/scan_item.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:kitchen_track/providers/stock_provider.dart';
import 'package:provider/provider.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

String _iName(Map r) => r['product_name']?.toString() ?? '—';
String _iQty(Map r) =>
    '${r['qty'] ?? '?'} ${r['unit']?['short_name'] ?? r['unit']?['unit'] ?? ''}';
String _iFromLoc(Map r) =>
    r['from_location']?['location']?.toString() ??
    r['from_location']?['name']?.toString() ??
    '—';
int _iId(Map r) => int.tryParse(r['id']?.toString() ?? '') ?? 0;

DateTime? _iExpiry(Map r) {
  final v = r['product']?['expiry']?.toString();
  return v != null ? DateTime.tryParse(v) : null;
}

DateTime? _iDefrost(Map r) {
  final v = r['product']?['defrost_date']?.toString();
  return v != null ? DateTime.tryParse(v) : null;
}

String? _iUid(Map r) => r['product']?['uid']?.toString();
String? _iBarcode(Map r) => r['product']?['barcode']?.toString();

// ── Screen ────────────────────────────────────────────────────────────────────

class ReceiveStockScreen extends StatefulWidget {
  const ReceiveStockScreen({super.key});

  @override
  State<ReceiveStockScreen> createState() => _ReceiveStockScreenState();
}

class _ReceiveStockScreenState extends State<ReceiveStockScreen> {
  Map<String, dynamic>? _location;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final prov = context.read<StockProvider>();
      prov.fetchAllLocations(auth.contextHeaders).then((_) {
        if (!mounted) return;
        final myLoc = auth.selectedLocation;
        if (myLoc != null && _location == null) {
          final match = context.read<StockProvider>().allLocations.firstWhere(
            (l) => l['id']?.toString() == myLoc['id']?.toString(),
            orElse: () => myLoc,
          );
          setState(() => _location = match);
          _load(loc: match);
        }
      });
    });
  }

  String _locName(Map<String, dynamic> loc) =>
      (loc['location'] ?? loc['name'] ?? '').toString();

  int? get _locationId => int.tryParse(_location?['id']?.toString() ?? '');

  void _load({Map<String, dynamic>? loc}) {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final id = int.tryParse((loc ?? _location)?['id']?.toString() ?? '');
    context.read<StockProvider>().fetchIncoming(
      auth.contextHeaders,
      locationId: id,
    );
  }

  Future<void> _scanReceive() async {
    context.read<ScanController>().clear();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanItem()),
    );
    if (!mounted) return;

    final code = context.read<ScanController>().barcode?.rawValue;
    if (code == null || code.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final prov = context.read<StockProvider>();
    final msg = await prov.scanReceive(
      code,
      auth.contextHeaders,
      locationId: _locationId,
    );

    if (msg != null) {
      _load();
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(prov.saveError ?? 'Receive failed'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _manualReceive(Map<String, dynamic> item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Receive Stock'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Confirm receipt of:',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 8),
            Text(
              _iName(item),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            Text(
              _iQty(item),
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'From: ${_iFromLoc(item)}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            if (_iExpiry(item) != null) ...[
              const SizedBox(height: 4),
              Text(
                'Expiry: ${DateFormat('dd MMM yyyy').format(_iExpiry(item)!)}',
                style: const TextStyle(fontSize: 12, color: Colors.deepOrange),
              ),
            ],
            if (_iDefrost(item) != null) ...[
              const SizedBox(height: 2),
              Text(
                'Defrost: ${DateFormat('dd MMM yyyy').format(_iDefrost(item)!)}',
                style: TextStyle(fontSize: 12, color: Colors.blue[700]),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Receive'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final prov = context.read<StockProvider>();
    final ok = await prov.receive(_iId(item), auth.contextHeaders);

    if (ok) {
      _load();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Stock received successfully'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(prov.saveError ?? 'Receive failed'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StockProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Stock'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Scan to receive',
            onPressed: _scanReceive,
          ),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      body: Column(
        children: [
          // ── Location picker ─────────────────────────────────────────────
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: DropdownButtonFormField<Map<String, dynamic>>(
              initialValue: _location,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Receiving location',
                prefixIcon: const Icon(Icons.my_location_rounded, size: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
              items: prov.allLocations.map((loc) {
                final name = _locName(loc);
                return DropdownMenuItem(
                  value: loc,
                  child: Text(name, overflow: TextOverflow.ellipsis),
                );
              }).toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => _location = v);
                _load(loc: v);
              },
            ),
          ),
          Expanded(child: _buildBody(prov)),
        ],
      ),
    );
  }

  Widget _buildBody(StockProvider prov) {
    if (_location == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.my_location_rounded, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'Select your receiving location above',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    if (prov.isLoadingIncoming) {
      return const Center(child: CircularProgressIndicator());
    }

    if (prov.incomingError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(
              prov.incomingError!,
              style: TextStyle(color: Colors.grey[600]),
            ),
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

    if (prov.incoming.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.move_to_inbox_rounded,
              size: 56,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'No incoming stock',
              style: TextStyle(color: Colors.grey[500]),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _scanReceive,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan to receive'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(appPadding),
        itemCount: prov.incoming.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _IncomingCard(
          item: prov.incoming[i],
          onScanReceive: _scanReceive,
          onManualReceive: () => _manualReceive(prov.incoming[i]),
          isSaving: prov.isSaving,
        ),
      ),
    );
  }
}

// ── Incoming card ─────────────────────────────────────────────────────────────

class _IncomingCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onScanReceive;
  final VoidCallback onManualReceive;
  final bool isSaving;

  const _IncomingCard({
    required this.item,
    required this.onScanReceive,
    required this.onManualReceive,
    required this.isSaving,
  });

  @override
  Widget build(BuildContext context) {
    final expiry = _iExpiry(item);
    final defrost = _iDefrost(item);
    final uid = _iUid(item);
    final barcode = _iBarcode(item);
    final hasCode =
        (uid != null && uid.isNotEmpty) ||
        (barcode != null && barcode.isNotEmpty);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: const Border(left: BorderSide(color: green, width: 3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.move_to_inbox_rounded,
                    color: green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _iName(item),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        _iQty(item),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'In-Transit',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),

            // Details
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 13,
                  color: Colors.grey[400],
                ),
                const SizedBox(width: 4),
                Text(
                  'From: ',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
                Text(
                  _iFromLoc(item),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),

            // Expiry / defrost
            if (expiry != null || defrost != null) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                children: [
                  if (expiry != null)
                    _DateChip(
                      icon: Icons.event_outlined,
                      label: 'Exp',
                      date: expiry,
                      color: expiry.isBefore(DateTime.now())
                          ? Colors.red
                          : Colors.deepOrange,
                    ),
                  if (defrost != null)
                    _DateChip(
                      icon: Icons.ac_unit_rounded,
                      label: 'Defrost',
                      date: defrost,
                      color: Colors.blue,
                    ),
                ],
              ),
            ],

            const SizedBox(height: 12),

            // Actions
            Row(
              children: [
                if (hasCode) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isSaving ? null : onScanReceive,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context).primaryColor,
                        side: BorderSide(color: Theme.of(context).primaryColor),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                      label: const Text('Scan', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isSaving ? null : onManualReceive,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                          ),
                    label: Text(
                      hasCode ? 'Manual' : 'Receive',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final DateTime date;
  final Color color;

  const _DateChip({
    required this.icon,
    required this.label,
    required this.date,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(
          '$label: ${DateFormat('dd MMM yyyy').format(date)}',
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
