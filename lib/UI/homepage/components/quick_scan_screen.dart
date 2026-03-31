import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/inventory/quick_scan_provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

class QuickScanScreen extends StatefulWidget {
  const QuickScanScreen({super.key});

  @override
  State<QuickScanScreen> createState() => _QuickScanScreenState();
}

class _QuickScanScreenState extends State<QuickScanScreen> {
  // No MobileScannerController — let each widget instance manage itself.
  // Incrementing this key forces Flutter to recreate the MobileScanner
  // widget from scratch (fresh autoStart) without any manual start/stop calls.
  int _scannerKey = 0;

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _qtyCtrl = TextEditingController(text: '0');
  Timer? _debounce;
  String _adjustmentMode = 'number';
  bool _hasScanned = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      if (mounted) setState(() {}); // keep clear-button reactive
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<QuickScanProvider>().reset();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _qtyCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ── Scanner ────────────────────────────────────────────────────────────────

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_hasScanned) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    _hasScanned = true; // prevents re-triggering before product view renders

    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await context.read<QuickScanProvider>().lookupByCode(
          barcode!.rawValue!,
          auth.contextHeaders,
        );
  }

  // ── Search ─────────────────────────────────────────────────────────────────

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.isEmpty) {
      context.read<QuickScanProvider>().clearSearch();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      context.read<QuickScanProvider>().searchProducts(value, auth.contextHeaders);
    });
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  void _reset() {
    _qtyCtrl.text = '0';
    _searchCtrl.clear();
    context.read<QuickScanProvider>().reset();
    // Incrementing the key disposes the old MobileScanner widget and creates
    // a new one that auto-starts cleanly — no manual start()/stop() needed.
    setState(() {
      _hasScanned = false;
      _adjustmentMode = 'number';
      _scannerKey++;
    });
  }

  Future<void> _deduct(String type) async {
    final input = double.tryParse(_qtyCtrl.text) ?? 0;
    if (input <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a quantity greater than 0')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final ok = await context.read<QuickScanProvider>().deduct(
          headers: auth.contextHeaders,
          actionType: type,
          inputValue: input,
          mode: _adjustmentMode,
        );

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            type == 'service' ? 'Marked as serviced' : 'Marked as waste',
          ),
          backgroundColor:
              type == 'service' ? Colors.green : Colors.red,
        ),
      );
      _reset();
    } else {
      final err =
          context.read<QuickScanProvider>().updateError ?? 'Failed to update';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: Colors.red),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final qsp = context.watch<QuickScanProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Scan'),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: qsp.product != null
          ? _buildProductView(qsp)
          : _buildScanView(qsp),
    );
  }

  // ── Scan + Search view (no product yet) ────────────────────────────────────

  Widget _buildScanView(QuickScanProvider qsp) {
    return Column(
      children: [
        // Camera
        SizedBox(
          height: MediaQuery.of(context).size.height * 0.38,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                key: ValueKey(_scannerKey),
                onDetect: _onDetect,
              ),
              // Viewfinder guide
              Center(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    border: Border.all(color: primaryColor, width: 2.5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              // Loading overlay when looking up
              if (qsp.isSearching && _hasScanned)
                Container(
                  color: Colors.black54,
                  child: const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),

        // Content below camera
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Lookup error / ready state
                if (qsp.lookupError != null)
                  _InfoBanner(
                    icon: Icons.error_outline,
                    message: qsp.lookupError!,
                    color: Colors.red,
                    trailing: TextButton(
                      onPressed: _reset,
                      child: const Text('Try Again'),
                    ),
                  )
                else if (!qsp.isSearching)
                  _InfoBanner(
                    icon: Icons.qr_code_scanner_rounded,
                    message: 'Point camera at a QR code or barcode',
                    color: primaryColor,
                  ),

                const SizedBox(height: 16),

                // OR divider
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'OR SEARCH BY NAME',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),

                const SizedBox(height: 12),

                // Search field
                TextField(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search product by name...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              context.read<QuickScanProvider>().clearSearch();
                            },
                          )
                        : null,
                  ),
                ),

                const SizedBox(height: 8),

                // Search results
                if (qsp.isSearching && _searchCtrl.text.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (qsp.searchResults.isNotEmpty)
                  ...qsp.searchResults.map((p) => _SearchResultTile(
                        product: p,
                        onTap: () {
                          _hasScanned = true;
                          _searchCtrl.clear();
                          // Switching to product view removes MobileScanner
                          // from the tree — camera stops automatically.
                          context.read<QuickScanProvider>().selectProduct(p);
                        },
                      ))
                else if (_searchCtrl.text.isNotEmpty &&
                    !qsp.isSearching)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'No products found for "${_searchCtrl.text}"',
                      style: TextStyle(
                        color: Colors.grey[500],
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Product update view ────────────────────────────────────────────────────

  Widget _buildProductView(QuickScanProvider qsp) {
    final p = qsp.product!;
    final color = p.statusColor;
    final unit = p.unitName ?? 'Units';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // ── Product header ────────────────────────────────────────────────
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: color.withValues(alpha: 0.4), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (p.categoryName != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        p.categoryName!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    p.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (p.uid != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'UID: ${p.uid}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),

                  // Current qty
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: color.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'CURRENT QUANTITY',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[500],
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: _formatQty(p.qty),
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                              TextSpan(
                                text: '  $unit',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: color.withValues(alpha: 0.8),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Expiry if present
                        if (p.expiry != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event_outlined,
                                size: 12,
                                color: p.isExpired
                                    ? Colors.red
                                    : Colors.grey[400],
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Exp: ${DateFormat('dd MMM yyyy').format(p.expiry!)}',
                                style: TextStyle(
                                  fontSize: 12,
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
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Adjustment ────────────────────────────────────────────────────
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'HOW MUCH ARE YOU REMOVING?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey[600],
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Mode toggle
                  Row(
                    children: [
                      Expanded(
                        child: _ModeButton(
                          label: 'By Qty ($unit)',
                          selected: _adjustmentMode == 'number',
                          onTap: () => setState(() {
                            _adjustmentMode = 'number';
                            _qtyCtrl.text = '0';
                          }),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ModeButton(
                          label: 'By Percent (%)',
                          selected: _adjustmentMode == 'percent',
                          onTap: () => setState(() {
                            _adjustmentMode = 'percent';
                            _qtyCtrl.text = '0';
                          }),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Qty input
                  TextField(
                    controller: _qtyCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 16),
                      suffixText: _adjustmentMode == 'number' ? unit : '%',
                      suffixStyle: TextStyle(
                          color: Colors.grey[600], fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // ── Action buttons ────────────────────────────────────────────────
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'SERVICE',
                  icon: Icons.check_circle_outline_rounded,
                  color: Colors.green.shade600,
                  loading: qsp.isUpdating,
                  onTap: () => _deduct('service'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  label: 'WASTE',
                  icon: Icons.delete_outline_rounded,
                  color: Colors.red.shade600,
                  loading: qsp.isUpdating,
                  onTap: () => _deduct('waste'),
                ),
              ),
            ],
          ),

          TextButton(
            onPressed: qsp.isUpdating ? null : _reset,
            style: TextButton.styleFrom(
              minimumSize: const Size(double.infinity, 44),
            ),
            child: const Text(
              'Cancel / Scan Again',
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  String _formatQty(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

// ── Helper widgets ─────────────────────────────────────────────────────────────

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color color;
  final Widget? trailing;

  const _InfoBanner({
    required this.icon,
    required this.message,
    required this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontSize: 13),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _SearchResultTile({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = product;
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        title: Text(
          p.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (p.uid != null)
              Text(
                'UID: ${p.uid}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontFamily: 'monospace',
                ),
              ),
            Row(
              children: [
                Text(
                  'Qty: ${p.qty} ${p.unitName ?? ''}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                if (p.locationName != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.location_on_outlined,
                      size: 12, color: primaryColor),
                  Text(
                    p.locationName!,
                    style: const TextStyle(fontSize: 12, color: primaryColor),
                  ),
                ],
              ],
            ),
          ],
        ),
        trailing: p.categoryName != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  p.categoryName!,
                  style: const TextStyle(fontSize: 11, color: primaryColor),
                ),
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? primaryColor : Colors.transparent,
          border: Border.all(color: primaryColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? Colors.white : primaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool loading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.loading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: loading
              ? const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  ),
                )
              : Column(
                  children: [
                    Icon(icon, color: Colors.white, size: 28),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
