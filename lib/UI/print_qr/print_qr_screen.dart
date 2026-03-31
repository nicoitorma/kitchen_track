import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/print_qr_provider.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class PrintQrScreen extends StatefulWidget {
  /// Pre-select a product (e.g. opened from a product card).
  final Product? initialProduct;

  const PrintQrScreen({super.key, this.initialProduct});

  @override
  State<PrintQrScreen> createState() => _PrintQrScreenState();
}

class _PrintQrScreenState extends State<PrintQrScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prov = context.read<PrintQrProvider>();
      if (widget.initialProduct != null) {
        prov.selectProduct(widget.initialProduct!);
      } else {
        prov.clearProduct();
      }
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      context.read<PrintQrProvider>().searchProducts(val, auth.contextHeaders);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Print QR Code'),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.qr_code_rounded, size: 18), text: 'Single'),
            Tab(
              icon: Icon(Icons.checklist_rounded, size: 18),
              text: 'Batch',
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _SingleTab(
            searchCtrl: _searchCtrl,
            onSearchChanged: _onSearchChanged,
          ),
          const _BatchTab(),
        ],
      ),
    );
  }
}

// ── Single Tab ────────────────────────────────────────────────────────────────

class _SingleTab extends StatelessWidget {
  final TextEditingController searchCtrl;
  final ValueChanged<String> onSearchChanged;

  const _SingleTab({
    required this.searchCtrl,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PrintQrProvider>();
    final product = prov.selectedProduct;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(appPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Product selection ────────────────────────────────────────────
          _SectionLabel('SELECT PRODUCT'),

          if (product == null) ...[
            TextField(
              controller: searchCtrl,
              onChanged: onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by name or UID…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: prov.isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
            if (prov.searchResults.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: prov.searchResults.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final p = prov.searchResults[i];
                    return ListTile(
                      title: Text(
                        p.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: p.uid != null
                          ? Text(
                              'UID: ${p.uid}',
                              style: const TextStyle(fontSize: 11),
                            )
                          : null,
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        prov.selectProduct(p);
                        searchCtrl.clear();
                      },
                    );
                  },
                ),
              ),
            ],
          ] else ...[
            _ProductInfoCard(product: product, onClear: prov.clearProduct),
          ],

          // ── Rest only when product is selected ───────────────────────────
          if (product != null) ...[
            if (product.uid == null || product.uid!.isEmpty) ...[
              const SizedBox(height: 16),
              _NoUidBanner(),
            ] else ...[
              const SizedBox(height: 24),

              _SectionLabel('PREVIEW'),
              Center(child: _LabelPreview(prov: prov, product: product)),

              const SizedBox(height: 24),

              _SectionLabel('LABEL SETTINGS'),
              _LabelSettingsSection(prov: prov),

              const SizedBox(height: 24),

              _SectionLabel('PRINT'),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(color: primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => prov.printSystem(product),
                  icon: const Icon(Icons.print_rounded),
                  label: const Text(
                    'Print / Share PDF',
                    style: TextStyle(fontSize: 15),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              _BluetoothSection(product: product),

              const SizedBox(height: 32),
            ],
          ],
        ],
      ),
    );
  }
}

// ── Batch Tab ─────────────────────────────────────────────────────────────────

class _BatchTab extends StatelessWidget {
  const _BatchTab();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PrintQrProvider>();
    final auth = context.read<AuthProvider>();

    return Column(
      children: [
        // ── Top bar: load / selection summary ──────────────────────────────
        Container(
          color: Colors.grey[50],
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              if (!prov.hasProductsLoaded && !prov.isLoadingAll) ...[
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => prov.fetchAllProducts(auth.contextHeaders),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Load Products by Category'),
                  ),
                ),
              ] else if (prov.isLoadingAll) ...[
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                const Text(
                  'Loading products…',
                  style: TextStyle(fontSize: 13),
                ),
              ] else ...[
                // Selection summary
                Expanded(
                  child: Text(
                    '${prov.selectedProductIds.length} selected'
                    ' · ${prov.selectedProducts.length} with UID',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: prov.selectAllProducts,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: primaryColor,
                  ),
                  child: const Text('All', style: TextStyle(fontSize: 12)),
                ),
                TextButton(
                  onPressed: prov.clearAllSelected,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: Colors.grey,
                  ),
                  child: const Text('None', style: TextStyle(fontSize: 12)),
                ),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  tooltip: 'Reload',
                  onPressed: () => prov.fetchAllProducts(auth.contextHeaders),
                  color: Colors.grey,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ],
          ),
        ),

        if (prov.loadAllError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              prov.loadAllError!,
              style: const TextStyle(fontSize: 12, color: Colors.red),
            ),
          ),

        // ── Category list ───────────────────────────────────────────────────
        Expanded(
          child: prov.hasProductsLoaded
              ? ListView.builder(
                  padding: const EdgeInsets.only(bottom: 16),
                  itemCount: prov.categoryKeys.length,
                  itemBuilder: (_, i) {
                    final cat = prov.categoryKeys[i];
                    final products = prov.productsByCategory[cat]!;
                    return _CategorySection(
                      categoryName: cat,
                      products: products,
                      prov: prov,
                    );
                  },
                )
              : const SizedBox.shrink(),
        ),

        // ── Bottom: settings + print buttons ───────────────────────────────
        if (prov.hasProductsLoaded) ...[
          const Divider(height: 1),
          _BatchBottomPanel(prov: prov),
        ],
      ],
    );
  }
}

// ── Category expansion tile ───────────────────────────────────────────────────

class _CategorySection extends StatelessWidget {
  final String categoryName;
  final List<Product> products;
  final PrintQrProvider prov;

  const _CategorySection({
    required this.categoryName,
    required this.products,
    required this.prov,
  });

  @override
  Widget build(BuildContext context) {
    final allSelected = prov.isCategoryFullySelected(products);
    final partiallySelected = prov.isCategoryPartiallySelected(products);

    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        childrenPadding: EdgeInsets.zero,
        backgroundColor: Colors.white,
        collapsedBackgroundColor: Colors.white,
        leading: Checkbox(
          value: allSelected ? true : (partiallySelected ? null : false),
          tristate: true,
          activeColor: primaryColor,
          onChanged: (_) => prov.toggleCategory(products),
        ),
        title: Text(
          categoryName,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          '${products.length} product${products.length == 1 ? '' : 's'}'
          ' · ${products.where((p) => p.uid != null && p.uid!.isNotEmpty).length} with UID',
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
        children: products.map((p) => _ProductCheckTile(p: p, prov: prov)).toList(),
      ),
    );
  }
}

// ── Product checkbox tile ─────────────────────────────────────────────────────

class _ProductCheckTile extends StatelessWidget {
  final Product p;
  final PrintQrProvider prov;

  const _ProductCheckTile({required this.p, required this.prov});

  @override
  Widget build(BuildContext context) {
    final hasUid = p.uid != null && p.uid!.isNotEmpty;
    final isSelected = prov.selectedProductIds.contains(p.id);

    return InkWell(
      onTap: () => prov.toggleProduct(p.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: isSelected,
              activeColor: primaryColor,
              onChanged: (_) => prov.toggleProduct(p.id),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: hasUid ? null : Colors.grey[400],
                    ),
                  ),
                  if (hasUid)
                    Text(
                      p.uid!,
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[500],
                        fontFamily: 'monospace',
                      ),
                    )
                  else
                    Text(
                      'No UID — cannot print',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.orange[700],
                      ),
                    ),
                ],
              ),
            ),
            if (!hasUid)
              Icon(Icons.warning_amber_rounded,
                  size: 16, color: Colors.orange[400]),
          ],
        ),
      ),
    );
  }
}

// ── Batch bottom panel ────────────────────────────────────────────────────────

class _BatchBottomPanel extends StatefulWidget {
  final PrintQrProvider prov;
  const _BatchBottomPanel({required this.prov});

  @override
  State<_BatchBottomPanel> createState() => _BatchBottomPanelState();
}

class _BatchBottomPanelState extends State<_BatchBottomPanel> {
  bool _showSettings = false;

  @override
  Widget build(BuildContext context) {
    final prov = widget.prov;
    final hasSelection = prov.selectedProducts.isNotEmpty;

    return Container(
      color: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Settings toggle
          InkWell(
            onTap: () => setState(() => _showSettings = !_showSettings),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 16, color: primaryColor),
                  const SizedBox(width: 6),
                  const Text(
                    'Label Settings',
                    style: TextStyle(
                      fontSize: 13,
                      color: primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _showSettings
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 20,
                    color: primaryColor,
                  ),
                ],
              ),
            ),
          ),

          if (_showSettings) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: _LabelSettingsSection(prov: prov),
            ),
            const Divider(height: 1),
          ],

          // Print buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Row(
              children: [
                // Copies
                Row(
                  children: [
                    Text(
                      'Copies',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _CopiesCounter(
                      value: prov.copies,
                      onDecrement: () => prov.setCopies(prov.copies - 1),
                      onIncrement: () => prov.setCopies(prov.copies + 1),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: hasSelection ? primaryColor : Colors.grey[300],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: hasSelection ? () => _printBatch(context, prov) : null,
                    icon: prov.isPrinting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.print_rounded, size: 18),
                    label: Text(
                      prov.isPrinting
                          ? 'Printing…'
                          : 'Print ${prov.selectedProducts.length} Labels',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // QL-700 hint
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 16, right: 16),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 13, color: Colors.blue[400]),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'For Brother QL-700: use Print/PDF and select the QL-700 driver. '
                    'Set label size to match your DK tape.',
                    style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printBatch(
      BuildContext context, PrintQrProvider prov) async {
    if (prov.isConnected) {
      // Bluetooth batch
      final ok = await prov.printBatchBluetooth();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'Batch sent to printer'
                  : (prov.btError ?? 'Batch print failed'),
            ),
            backgroundColor: ok ? Colors.green : Colors.red,
          ),
        );
      }
    } else {
      // PDF system print
      await prov.printBatchSystem();
    }
  }
}

// ── Label settings (shared between tabs) ─────────────────────────────────────

class _LabelSettingsSection extends StatelessWidget {
  final PrintQrProvider prov;
  const _LabelSettingsSection({required this.prov});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<LabelSize>(
          key: ValueKey(prov.selectedSize.name),
          initialValue: prov.selectedSize,
          decoration: InputDecoration(
            labelText: 'Paper Size',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 14,
            ),
          ),
          items: PrintQrProvider.labelSizes
              .map(
                (s) => DropdownMenuItem(
                  value: s,
                  child: Text(s.name, style: const TextStyle(fontSize: 13)),
                ),
              )
              .toList(),
          onChanged: (s) {
            if (s != null) prov.setSize(s);
          },
        ),
        const SizedBox(height: 4),
        _ToggleRow('Show Product Name', prov.showName, prov.toggleShowName),
        _ToggleRow('Show Expiry Date', prov.showExpiry, prov.toggleShowExpiry),
        _ToggleRow('Show Category', prov.showCategory, prov.toggleShowCategory),
        _ToggleRow('Show Quantity', prov.showQty, prov.toggleShowQty),
      ],
    );
  }
}

// ── Product info card ─────────────────────────────────────────────────────────

class _ProductInfoCard extends StatelessWidget {
  final Product product;
  final VoidCallback onClear;

  const _ProductInfoCard({required this.product, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
      decoration: BoxDecoration(
        color: primaryColor.withValues(alpha: 0.05),
        border: Border.all(color: primaryColor.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(Icons.inventory_2_outlined, size: 18, color: primaryColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (product.uid != null)
                  Text(
                    'UID: ${product.uid}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      fontFamily: 'monospace',
                    ),
                  ),
                if (product.categoryName != null)
                  Text(
                    product.categoryName!,
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 20),
            onPressed: onClear,
            tooltip: 'Change product',
            color: Colors.grey,
          ),
        ],
      ),
    );
  }
}

// ── Label preview widget ──────────────────────────────────────────────────────

class _LabelPreview extends StatelessWidget {
  final PrintQrProvider prov;
  final Product product;

  const _LabelPreview({required this.prov, required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 280),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (prov.showName)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                product.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          if (prov.showCategory && product.categoryName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                product.categoryName!,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ),
          QrImageView(
            data: product.uid!,
            version: QrVersions.auto,
            size: 160,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.uid!,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[500],
              fontFamily: 'monospace',
            ),
            textAlign: TextAlign.center,
          ),
          if (prov.showExpiry && product.expiry != null) ...[
            const SizedBox(height: 4),
            Text(
              'Exp: ${DateFormat('dd MMM yyyy').format(product.expiry!)}',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
          ],
          if (prov.showQty) ...[
            const SizedBox(height: 4),
            Text(
              'Qty: ${_fmtQty(product.qty)} ${product.unitName ?? ''}',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
          ],
        ],
      ),
    );
  }

  String _fmtQty(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

// ── Bluetooth section ─────────────────────────────────────────────────────────

class _BluetoothSection extends StatelessWidget {
  final Product product;
  const _BluetoothSection({required this.product});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PrintQrProvider>();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bluetooth_rounded,
                size: 18,
                color: Colors.blueAccent,
              ),
              const SizedBox(width: 6),
              const Text(
                'Bluetooth Label Printer',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              if (prov.isConnected)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green[300]!),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 7, color: Colors.green[600]),
                      const SizedBox(width: 4),
                      Text(
                        'Connected',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.green[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 6),

          if (!prov.isConnected)
            Text(
              'Pair your printer via Android Settings → Bluetooth first, then select it below.',
              style: TextStyle(fontSize: 11, color: Colors.grey[500]),
            ),

          const SizedBox(height: 10),

          if (prov.connectedDevice != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.green[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.print_rounded, color: Colors.green[700], size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      prov.connectedDevice!.name,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.green[800],
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: prov.disconnectDevice,
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Disconnect',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (!prov.isConnected) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blueAccent,
                  side: const BorderSide(color: Colors.blueAccent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed:
                    prov.isLoadingDevices ? null : prov.loadPairedDevices,
                icon: prov.isLoadingDevices
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.blueAccent,
                        ),
                      )
                    : const Icon(Icons.bluetooth_searching_rounded),
                label: Text(
                  prov.isLoadingDevices ? 'Loading…' : 'Load Paired Printers',
                ),
              ),
            ),

            if (prov.btDevices.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: prov.btDevices.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) =>
                      _DeviceTile(device: prov.btDevices[i]),
                ),
              ),
            ],
          ],

          if (prov.btError != null) ...[
            const SizedBox(height: 8),
            Text(
              prov.btError!,
              style: TextStyle(
                fontSize: 12,
                color: prov.btDevices.isEmpty && !prov.isConnected
                    ? Colors.grey[600]
                    : Colors.red,
              ),
            ),
          ],

          if (prov.isConnected) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: prov.isPrinting
                    ? null
                    : () async {
                        final ok = await prov.printBluetooth(product);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Sent to printer'
                                    : (prov.btError ?? 'Print failed'),
                              ),
                              backgroundColor: ok ? Colors.green : Colors.red,
                            ),
                          );
                        }
                      },
                icon: prov.isPrinting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.print_rounded),
                label: Text(prov.isPrinting ? 'Printing…' : 'Print Label'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Device tile ───────────────────────────────────────────────────────────────

class _DeviceTile extends StatelessWidget {
  final BluetoothInfo device;
  const _DeviceTile({required this.device});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PrintQrProvider>();

    return ListTile(
      dense: true,
      leading: const Icon(Icons.print_rounded, color: Colors.grey, size: 20),
      title: Text(
        device.name,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        device.macAdress,
        style: const TextStyle(fontSize: 11),
      ),
      trailing: prov.isConnecting
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.chevron_right_rounded, size: 18),
      onTap: prov.isConnecting ? null : () => prov.connectDevice(device),
    );
  }
}

// ── No UID warning ────────────────────────────────────────────────────────────

class _NoUidBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 20),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'This product has no UID. A UID is required to generate a QR code.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Shared small widgets ──────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.grey[500],
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final void Function(bool) onChanged;

  const _ToggleRow(this.label, this.value, this.onChanged);

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      title: Text(label, style: const TextStyle(fontSize: 14)),
      value: value,
      onChanged: onChanged,
      activeTrackColor: primaryColor,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }
}

class _CopiesCounter extends StatelessWidget {
  final int value;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _CopiesCounter({
    required this.value,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: value > 1 ? onDecrement : null,
          color: primaryColor,
          iconSize: 20,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: value < 99 ? onIncrement : null,
          color: primaryColor,
          iconSize: 20,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ],
    );
  }
}
