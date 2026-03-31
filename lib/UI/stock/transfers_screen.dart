import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/UI/homepage/components/scan_item.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:kitchen_track/providers/stock_provider.dart';
import 'package:provider/provider.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

String _tName(Map r) => r['product_name']?.toString() ?? '—';
String _tQty(Map r) =>
    '${r['qty'] ?? '?'} ${r['unit']?['short_name'] ?? r['unit']?['unit'] ?? ''}';
String _tToLoc(Map r) =>
    r['to_location']?['location']?.toString() ??
    r['to_location']?['name']?.toString() ??
    '—';
String _tRequester(Map r) =>
    r['requester']?['name']?.toString() ??
    r['requester']?['username']?.toString() ??
    '';
int _tId(Map r) => int.tryParse(r['id']?.toString() ?? '') ?? 0;

// ── Screen ────────────────────────────────────────────────────────────────────

class TransfersScreen extends StatefulWidget {
  const TransfersScreen({super.key});

  @override
  State<TransfersScreen> createState() => _TransfersScreenState();
}

class _TransfersScreenState extends State<TransfersScreen> {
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

  int? get _locationId =>
      int.tryParse(_location?['id']?.toString() ?? '');

  void _load({Map<String, dynamic>? loc}) {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    final id = int.tryParse((loc ?? _location)?['id']?.toString() ?? '');
    context.read<StockProvider>().fetchTransfers(auth.contextHeaders, locationId: id);
  }

  Future<void> _scanDispatch() async {
    context.read<ScanController>().clear();
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const ScanItem()));
    if (!mounted) return;

    final uid = context.read<ScanController>().barcode?.rawValue;
    if (uid == null || uid.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    final prov = context.read<StockProvider>();
    final msg = await prov.scanDispatch(uid, auth.contextHeaders,
        locationId: _locationId);

    if (msg != null) {
      _load();
      messenger.showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ));
    } else {
      messenger.showSnackBar(SnackBar(
        content: Text(prov.saveError ?? 'Dispatch failed'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  void _showManualDispatch(Map<String, dynamic> transfer) {
    final prov = context.read<StockProvider>();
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
        child: _ManualDispatchSheet(
          transfer: transfer,
          onDispatched: () {
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Dispatched successfully'),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StockProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfers'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner_rounded),
            tooltip: 'Scan to dispatch',
            onPressed: _scanDispatch,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Location picker ─────────────────────────────────────────────
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: DropdownButtonFormField<Map<String, dynamic>>(
              value: _location,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Dispatching from location',
                prefixIcon: const Icon(Icons.my_location_rounded, size: 18),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
            Text('Select your dispatching location above',
                style: TextStyle(color: Colors.grey[500])),
          ],
        ),
      );
    }

    if (prov.isLoadingTransfers) {
      return const Center(child: CircularProgressIndicator());
    }

    if (prov.transfersError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(prov.transfersError!,
                style: TextStyle(color: Colors.grey[600])),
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

    if (prov.transfers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_shipping_outlined,
                size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text('No pending transfer requests',
                style: TextStyle(color: Colors.grey[500])),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _scanDispatch,
              style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white),
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan to dispatch'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(appPadding),
        itemCount: prov.transfers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _TransferCard(
          transfer: prov.transfers[i],
          onScanDispatch: _scanDispatch,
          onManualDispatch: () => _showManualDispatch(prov.transfers[i]),
        ),
      ),
    );
  }
}

// ── Transfer card ─────────────────────────────────────────────────────────────

class _TransferCard extends StatelessWidget {
  final Map<String, dynamic> transfer;
  final VoidCallback onScanDispatch;
  final VoidCallback onManualDispatch;

  const _TransferCard({
    required this.transfer,
    required this.onScanDispatch,
    required this.onManualDispatch,
  });

  @override
  Widget build(BuildContext context) {
    final requester = _tRequester(transfer);
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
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
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.swap_horiz_rounded,
                      color: orange, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tName(transfer),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        _tQty(transfer),
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('Pending',
                      style: TextStyle(
                          fontSize: 11,
                          color: orange,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 13, color: Colors.grey[400]),
                const SizedBox(width: 4),
                Text('To: ',
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey[500])),
                Text(_tToLoc(transfer),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
                if (requester.isNotEmpty) ...[
                  const Spacer(),
                  Icon(Icons.person_outline_rounded,
                      size: 13, color: Colors.grey[400]),
                  const SizedBox(width: 4),
                  Text(requester,
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey[500])),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onScanDispatch,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).primaryColor,
                      side: BorderSide(color: Theme.of(context).primaryColor),
                      padding:
                          const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 16),
                    label: const Text('Scan',
                        style: TextStyle(fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onManualDispatch,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: orange,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.touch_app_rounded, size: 16),
                    label: const Text('Manual',
                        style: TextStyle(fontSize: 13)),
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

// ── Manual dispatch sheet ─────────────────────────────────────────────────────

class _ManualDispatchSheet extends StatefulWidget {
  final Map<String, dynamic> transfer;
  final VoidCallback onDispatched;

  const _ManualDispatchSheet({
    required this.transfer,
    required this.onDispatched,
  });

  @override
  State<_ManualDispatchSheet> createState() => _ManualDispatchSheetState();
}

class _ManualDispatchSheetState extends State<_ManualDispatchSheet> {
  List<Product> _products = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthProvider>();
    final prov = context.read<StockProvider>();
    final name = _tName(widget.transfer);
    final result =
        await prov.fetchProductsForDispatch(name, auth.contextHeaders);
    if (mounted) {
      setState(() {
        _products = result;
        _loading = false;
        if (result.isEmpty) _error = 'No matching products found at your location.';
      });
    }
  }

  Future<void> _dispatch(Product product) async {
    final auth = context.read<AuthProvider>();
    final prov = context.read<StockProvider>();
    final ok = await prov.dispatch(
        _tId(widget.transfer), product.id, auth.contextHeaders);
    if (!mounted) return;
    if (ok) {
      widget.onDispatched();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(prov.saveError ?? 'Dispatch failed'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StockProvider>();
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Text('Dispatch: ${_tName(widget.transfer)}',
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700)),
          Text('Needed: ${_tQty(widget.transfer)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 8),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!,
                  style: TextStyle(color: Colors.grey[600], fontSize: 13)),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _products.length,
                itemBuilder: (_, i) {
                  final p = _products[i];
                  final expiry = p.expiry != null
                      ? 'Exp: ${DateFormat('dd MMM yyyy').format(p.expiry!)}'
                      : null;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(p.name,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      [
                        '${p.qty} ${p.unitName ?? ''}',
                        if (expiry != null) expiry,
                      ].join('  ·  '),
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500]),
                    ),
                    trailing: prov.isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2))
                        : ElevatedButton(
                            onPressed: () => _dispatch(p),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(6)),
                              elevation: 0,
                            ),
                            child: const Text('Dispatch',
                                style: TextStyle(fontSize: 12)),
                          ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
