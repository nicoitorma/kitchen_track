import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/stock_provider.dart';
import 'package:provider/provider.dart';

class RequestStockScreen extends StatefulWidget {
  const RequestStockScreen({super.key});

  @override
  State<RequestStockScreen> createState() => _RequestStockScreenState();
}

class _RequestStockScreenState extends State<RequestStockScreen> {
  // Current location: where the user is; products here are shown; to_location_id
  Map<String, dynamic>? _myLocation;
  // Request from: source location; from_location_id in cart items
  Map<String, dynamic>? _fromLocation;

  final TextEditingController _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final prov = context.read<StockProvider>();
      prov.fetchAllLocations(auth.contextHeaders).then((_) {
        if (!mounted) return;
        final myLoc = auth.selectedLocation;
        if (myLoc != null && _myLocation == null) {
          final match = context.read<StockProvider>().allLocations.firstWhere(
                (l) => l['id']?.toString() == myLoc['id']?.toString(),
                orElse: () => myLoc,
              );
          _selectMyLocation(match);
        }
      });
      prov.fetchUnits(auth.contextHeaders);
    });
  }

  String _locName(Map<String, dynamic> loc) =>
      (loc['location'] ?? loc['name'] ?? '').toString();

  bool _sameLocation(Map<String, dynamic>? a, Map<String, dynamic>? b) =>
      a != null && b != null && a['id']?.toString() == b['id']?.toString();

  void _selectMyLocation(Map<String, dynamic> loc) {
    if (_sameLocation(loc, _fromLocation)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '"${_locName(loc)}" is already selected as Request from. Choose a different location.'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _myLocation = loc);
  }

  void _selectFromLocation(Map<String, dynamic> loc) {
    if (_sameLocation(loc, _myLocation)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            '"${_locName(loc)}" is already your current location. Choose a different source.'),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }
    setState(() => _fromLocation = loc);
    final auth = context.read<AuthProvider>();
    final id = int.tryParse(loc['id'].toString()) ?? 0;
    context.read<StockProvider>().fetchSourceProducts(id, auth.contextHeaders);
  }

  void _showAddToCartSheet(Product product) {
    final prov = context.read<StockProvider>();
    final fromId = int.tryParse(_fromLocation!['id'].toString()) ?? 0;
    final fromName = _locName(_fromLocation!);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddToCartSheet(
        product: product,
        fromLocationId: fromId,
        fromLocationName: fromName,
        units: prov.units,
        onAdd: (qty, unitId, unitName) {
          prov.addToCart(product.name, qty, unitId, unitName, fromId, fromName);
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('${product.name} added to cart'),
            duration: const Duration(seconds: 1),
            behavior: SnackBarBehavior.floating,
          ));
        },
      ),
    );
  }

  void _showCart() {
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
        child: _CartSheet(toLocation: _myLocation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StockProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Request Stock'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (prov.cartCount > 0)
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart_outlined),
                  onPressed: _showCart,
                  tooltip: 'View cart',
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${prov.cartCount}',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Source + filter bar ─────────────────────────────────────────
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Current location (products shown here; to_location_id)
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<Map<String, dynamic>>(
                        value: _myLocation,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Current location',
                          prefixIcon: const Icon(
                              Icons.my_location_rounded,
                              size: 18),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                        items: prov.allLocations.map((loc) {
                          final name = (loc['location'] ?? loc['name'] ?? '')
                              .toString();
                          return DropdownMenuItem(
                            value: loc,
                            child: Text(name,
                                overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) _selectMyLocation(v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Low Stock',
                          style: TextStyle(fontSize: 12)),
                      selected: prov.showLowStockOnly,
                      onSelected: (_) => prov.toggleLowStockFilter(),
                      selectedColor: Theme.of(context).primaryColor.withValues(alpha: 0.15),
                      checkmarkColor: Theme.of(context).primaryColor,
                      labelStyle: TextStyle(
                        color: prov.showLowStockOnly
                            ? Theme.of(context).primaryColor
                            : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Request from (source; from_location_id)
                DropdownButtonFormField<Map<String, dynamic>>(
                  value: _fromLocation,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Request from (source location)',
                    helperText: 'Products available here will be listed below',
                    helperStyle: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        size: 18),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                  items: prov.allLocations.map((loc) {
                    final name =
                        (loc['location'] ?? loc['name'] ?? '').toString();
                    return DropdownMenuItem(
                      value: loc,
                      child: Text(name, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) _selectFromLocation(v);
                  },
                ),
                const SizedBox(height: 10),

                // Search bar
                TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _search = v.trim()),
                  decoration: InputDecoration(
                    hintText: _fromLocation == null
                        ? 'Search products...'
                        : 'Search in ${_locName(_fromLocation!)}...',
                    hintStyle:
                        TextStyle(fontSize: 13, color: Colors.grey[400]),
                    prefixIcon:
                        const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _search.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _search = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                  ),
                ),
              ],
            ),
          ),

          // ── Products ────────────────────────────────────────────────────
          Expanded(child: _buildProducts(prov)),
        ],
      ),
      floatingActionButton: prov.cartCount > 0
          ? FloatingActionButton.extended(
              onPressed: _showCart,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text('Cart (${prov.cartCount})'),
            )
          : null,
    );
  }

  Widget _buildProducts(StockProvider prov) {
    if (_fromLocation == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_searching_rounded,
                size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text('Select "Request from" to browse available stock',
                style: TextStyle(color: Colors.grey[500])),
          ],
        ),
      );
    }

    if (prov.isLoadingProducts) {
      return const Center(child: CircularProgressIndicator());
    }

    if (prov.productsError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(prov.productsError!,
                style: TextStyle(color: Colors.grey[600])),
          ],
        ),
      );
    }

    final query = _search.toLowerCase();
    final products = prov.filteredProducts
        .where((p) => query.isEmpty || p.name.toLowerCase().contains(query))
        .toList();

    if (products.isEmpty) {
      return Center(
        child: Text(
          query.isNotEmpty
              ? 'No products match "$_search"'
              : prov.showLowStockOnly
                  ? 'No low-stock items at ${_locName(_fromLocation!)}'
                  : 'No products found at ${_locName(_fromLocation!)}',
          style: TextStyle(color: Colors.grey[500]),
        ),
      );
    }

    final fromId =
        int.tryParse(_fromLocation?['id']?.toString() ?? '') ?? 0;

    return RefreshIndicator(
      onRefresh: () async {
        final auth = context.read<AuthProvider>();
        final id = int.tryParse(_fromLocation!['id'].toString()) ?? 0;
        await prov.fetchSourceProducts(id, auth.contextHeaders);
      },
      child: ListView.separated(
        padding: const EdgeInsets.all(appPadding),
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _ProductCard(
          product: products[i],
          inCart: prov.isInCart(products[i].name, fromId),
          disabled: _myLocation == null,
          onAdd: () => _showAddToCartSheet(products[i]),
        ),
      ),
    );
  }
}

// ── Product card ──────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool inCart;
  final bool disabled;
  final VoidCallback onAdd;

  const _ProductCard({
    required this.product,
    required this.inCart,
    required this.disabled,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final color = product.statusColor;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _chip(
                        '${_fmt(product.qty)} ${product.unitName ?? ''}',
                        color,
                      ),
                      if (product.categoryName != null) ...[
                        const SizedBox(width: 6),
                        _chip(product.categoryName!, Colors.grey),
                      ],
                    ],
                  ),
                  if (product.expiry != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.event_outlined,
                            size: 12, color: Colors.grey[400]),
                        const SizedBox(width: 4),
                        Text(
                          'Exp: ${DateFormat('dd MMM yyyy').format(product.expiry!)}',
                          style: TextStyle(
                            fontSize: 11,
                            color: product.isExpired
                                ? Colors.red
                                : Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            inCart
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_rounded,
                            size: 14, color: Theme.of(context).primaryColor),
                        const SizedBox(width: 4),
                        Text('In cart',
                            style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).primaryColor,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                : ElevatedButton.icon(
                    onPressed: disabled ? null : onAdd,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Add',
                        style: TextStyle(fontSize: 13)),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600),
        ),
      );

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

// ── Add to cart sheet ─────────────────────────────────────────────────────────

class _AddToCartSheet extends StatefulWidget {
  final Product product;
  final int fromLocationId;
  final String fromLocationName;
  final List<Map<String, dynamic>> units;
  final void Function(double qty, int unitId, String unitName) onAdd;

  const _AddToCartSheet({
    required this.product,
    required this.fromLocationId,
    required this.fromLocationName,
    required this.units,
    required this.onAdd,
  });

  @override
  State<_AddToCartSheet> createState() => _AddToCartSheetState();
}

class _AddToCartSheetState extends State<_AddToCartSheet> {
  late final TextEditingController _qtyCtrl;
  int? _unitId;
  String _unitName = '';

  @override
  void initState() {
    super.initState();
    _qtyCtrl = TextEditingController(text: '1');
    _unitId = widget.product.unitId;
    _unitName = widget.product.unitName ?? '';
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _adjustQty(int delta) {
    final cur = double.tryParse(_qtyCtrl.text) ?? 1;
    final next = (cur + delta).clamp(1, 9999).toDouble();
    _qtyCtrl.text =
        next == next.truncateToDouble() ? next.toInt().toString() : next.toString();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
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
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text(widget.product.name,
              style: const TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            'Available: ${widget.product.qty} ${widget.product.unitName ?? ''}  ·  From: ${widget.fromLocationName}',
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          ),
          const SizedBox(height: 20),

          // Qty row
          Row(
            children: [
              const Text('Quantity:',
                  style: TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
              const Spacer(),
              IconButton(
                onPressed: () => _adjustQty(-1),
                icon: const Icon(Icons.remove_circle_outline),
                color: Theme.of(context).primaryColor,
              ),
              SizedBox(
                width: 70,
                child: TextField(
                  controller: _qtyCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _adjustQty(1),
                icon: const Icon(Icons.add_circle_outline),
                color: Theme.of(context).primaryColor,
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Unit picker
          if (widget.units.isNotEmpty)
            DropdownButtonFormField<int>(
              initialValue: _unitId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Unit',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10)),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
              ),
              items: widget.units.map((u) {
                final id = int.tryParse(u['id'].toString()) ?? 0;
                final name =
                    u['short_name']?.toString() ?? u['unit']?.toString() ?? '';
                return DropdownMenuItem(value: id, child: Text(name));
              }).toList(),
              onChanged: (v) {
                if (v == null) return;
                final u = widget.units.firstWhere(
                    (u) => u['id'].toString() == v.toString(),
                    orElse: () => {});
                setState(() {
                  _unitId = v;
                  _unitName = u['short_name']?.toString() ??
                      u['unit']?.toString() ??
                      '';
                });
              },
            ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                final qty = double.tryParse(_qtyCtrl.text) ?? 1;
                if (qty <= 0) return;
                if (_unitId == null) return;
                widget.onAdd(qty, _unitId!, _unitName);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Add to Cart',
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Cart sheet ────────────────────────────────────────────────────────────────

class _CartSheet extends StatelessWidget {
  final Map<String, dynamic>? toLocation;

  const _CartSheet({this.toLocation});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<StockProvider>();
    final auth = context.read<AuthProvider>();
    final toLocationId =
        int.tryParse(toLocation?['id']?.toString() ?? '') ?? 0;
    final toLocationName =
        (toLocation?['location'] ?? toLocation?['name'] ?? 'Not selected')
            .toString();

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
          Row(
            children: [
              Text('Cart (${prov.cartCount})',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              const Spacer(),
              TextButton(
                onPressed: prov.cart.isEmpty ? null : prov.clearCart,
                child: const Text('Clear all',
                    style: TextStyle(color: Colors.red, fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Destination
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: toLocation == null
                  ? Colors.orange.shade50
                  : Theme.of(context).primaryColor.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: toLocation == null
                  ? Border.all(color: Colors.orange.shade200)
                  : null,
            ),
            child: Row(
              children: [
                Icon(
                  toLocation == null
                      ? Icons.warning_amber_rounded
                      : Icons.location_on_rounded,
                  size: 14,
                  color: toLocation == null
                      ? Colors.orange.shade700
                      : Theme.of(context).primaryColor,
                ),
                const SizedBox(width: 6),
                Text(
                  toLocation == null
                      ? 'No current location selected — go back to pick one'
                      : 'Deliver to: ',
                  style: TextStyle(
                      fontSize: 12,
                      color: toLocation == null
                          ? Colors.orange.shade800
                          : Colors.grey[600]),
                ),
                if (toLocation != null)
                  Text(toLocationName,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (prov.cart.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No items in cart',
                    style: TextStyle(color: Colors.grey[500])),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: prov.cart.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final item = prov.cart[i];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(item.productName,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${item.qty} ${item.unitName}  ·  from ${item.fromLocationName}',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey[500]),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Colors.red, size: 20),
                      onPressed: () => prov.removeFromCart(i),
                    ),
                  );
                },
              ),
            ),

          if (prov.saveError != null) ...[
            const SizedBox(height: 8),
            Text(prov.saveError!,
                style: const TextStyle(color: Colors.red, fontSize: 12)),
          ],

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: (prov.cart.isEmpty ||
                      prov.isSaving ||
                      toLocationId == 0)
                  ? null
                  : () async {
                      final ok = await prov.submitRequests(
                          auth.contextHeaders, toLocationId);
                      if (ok && context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Requests submitted successfully'),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: prov.isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Requests',
                      style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
