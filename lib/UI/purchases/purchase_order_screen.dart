import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/purchase_provider.dart';
import 'package:provider/provider.dart';

class PurchaseOrderScreen extends StatefulWidget {
  const PurchaseOrderScreen({super.key});

  @override
  State<PurchaseOrderScreen> createState() => _PurchaseOrderScreenState();
}

class _PurchaseOrderScreenState extends State<PurchaseOrderScreen> {
  final _notesCtrl = TextEditingController();

  List<Map<String, dynamic>> _locations = [];
  Map<String, dynamic>? _selectedLocation;
  bool _loadingLocations = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PurchaseProvider>().clearItems();
        _loadLocations();
      }
    });
  }

  Future<void> _loadLocations() async {
    final auth = context.read<AuthProvider>();
    final estId = auth.selectedEstablishment?['id'];
    if (estId == null) {
      setState(() => _loadingLocations = false);
      return;
    }
    try {
      final locs = await auth.fetchLocations(int.parse(estId.toString()));
      if (!mounted) return;
      setState(() {
        _locations = locs;
        // Pre-select the active location if set
        final active = auth.selectedLocation;
        if (active != null) {
          _selectedLocation = locs.firstWhere(
            (l) => l['id']?.toString() == active['id']?.toString(),
            orElse: () => locs.isNotEmpty ? locs.first : active,
          );
        } else if (locs.length == 1) {
          _selectedLocation = locs.first;
        }
        _loadingLocations = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingLocations = false);
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final headers = context.read<AuthProvider>().contextHeaders;
    final locationId = _selectedLocation != null
        ? int.tryParse(_selectedLocation!['id'].toString())
        : null;
    await context.read<PurchaseProvider>().generateItems(
          headers,
          locationId: locationId,
        );
  }

  void _addManualItem() {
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
        child: _AddItemSheet(
          onAdd: (item) => prov.setItems([...prov.generatedItems, item]),
        ),
      ),
    );
  }

  void _removeItem(int index) {
    final prov = context.read<PurchaseProvider>();
    final updated = List<Map<String, dynamic>>.from(prov.generatedItems)
      ..removeAt(index);
    prov.setItems(updated);
  }

  void _toggleIncluded(int index, bool value) {
    final prov = context.read<PurchaseProvider>();
    final updated = List<Map<String, dynamic>>.from(prov.generatedItems);
    updated[index] = {...updated[index], 'included': value};
    prov.setItems(updated);
  }

  void _editQty(int index, String value) {
    final prov = context.read<PurchaseProvider>();
    final updated = List<Map<String, dynamic>>.from(prov.generatedItems);
    updated[index] = {
      ...updated[index],
      'suggested_qty': double.tryParse(value) ?? updated[index]['suggested_qty'],
    };
    prov.setItems(updated);
  }

  Future<void> _confirm() async {
    final prov = context.read<PurchaseProvider>();
    if (prov.generatedItems.isEmpty) return;

    final included = prov.generatedItems.where((i) => i['included'] != false).toList();
    if (included.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Include at least one item.')),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final headers = context.read<AuthProvider>().contextHeaders;
    final ok = await prov.createOrder(
      headers,
      items: included,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Purchase order confirmed.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(prov.saveError ?? 'Failed to create order.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PurchaseProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Purchase Order'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: _addManualItem,
            icon: const Icon(Icons.add, color: Colors.white, size: 18),
            label: const Text(
              'Add Item',
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Location + Generate ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Location dropdown
                _loadingLocations
                    ? InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Location',
                          prefixIcon: const Icon(Icons.location_on_outlined, size: 18),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: Colors.grey[400],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('Loading locations...', style: TextStyle(color: Colors.grey[400], fontSize: 14)),
                          ],
                        ),
                      )
                    : DropdownButtonFormField<Map<String, dynamic>>(
                        value: _selectedLocation,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Location',
                          prefixIcon: const Icon(Icons.location_on_outlined, size: 18),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: Colors.grey.shade300),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: primaryColor, width: 1.5),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        hint: Text(
                          _locations.isEmpty ? 'No locations available' : 'All locations',
                          style: TextStyle(color: Colors.grey[400], fontSize: 14),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('All locations'),
                          ),
                          ..._locations.map((loc) => DropdownMenuItem(
                                value: loc,
                                child: Text(
                                  (loc['location'] ?? loc['name'] ?? '').toString(),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              )),
                        ],
                        onChanged: (v) => setState(() => _selectedLocation = v),
                      ),
                const SizedBox(height: 10),

                // Generate button
                OutlinedButton.icon(
                  onPressed: prov.isGenerating ? null : _generate,
                  icon: prov.isGenerating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(
                    prov.isGenerating
                        ? 'Generating...'
                        : _selectedLocation != null
                            ? 'Generate from Low Stock · ${((_selectedLocation!['location'] ?? _selectedLocation!['name']) ?? '').toString()}'
                            : 'Generate from Low Stock',
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    side: const BorderSide(color: primaryColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          if (prov.generateError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                prov.generateError!,
                style: TextStyle(color: Colors.grey[500], fontSize: 13),
              ),
            ),

          // ── Items list ───────────────────────────────────────────────────
          Expanded(
            child: prov.generatedItems.isEmpty
                ? Center(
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
                          'No items yet.\nGenerate from low stock or add manually.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: prov.generatedItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _ItemRow(
                      item: prov.generatedItems[i],
                      onToggle: (v) => _toggleIncluded(i, v),
                      onQtyChanged: (v) => _editQty(i, v),
                      onRemove: () => _removeItem(i),
                    ),
                  ),
          ),

          // ── Notes + confirm ──────────────────────────────────────────────
          if (prov.generatedItems.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Notes (optional)',
                      hintStyle: TextStyle(color: Colors.grey[400]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: prov.isSaving ? null : _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: prov.isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Confirm Order',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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

// ── Item row ───────────────────────────────────────────────────────────────────

class _ItemRow extends StatefulWidget {
  final Map<String, dynamic> item;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onQtyChanged;
  final VoidCallback onRemove;

  const _ItemRow({
    required this.item,
    required this.onToggle,
    required this.onQtyChanged,
    required this.onRemove,
  });

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    final qty = widget.item['suggested_qty'];
    _ctrl = TextEditingController(
      text: qty is double
          ? (qty == qty.truncateToDouble()
              ? qty.toInt().toString()
              : qty.toStringAsFixed(2))
          : qty?.toString() ?? '0',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final included = item['included'] != false;

    return Opacity(
      opacity: included ? 1.0 : 0.5,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: [
            // Include checkbox
            Checkbox(
              value: included,
              onChanged: (v) => widget.onToggle(v ?? true),
              activeColor: primaryColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
            ),

            // Product info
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
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Text(
                        'No supplier',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  if (item['current_qty'] != null)
                    Text(
                      'In stock: ${item['current_qty']}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                ],
              ),
            ),

            // Qty input
            SizedBox(
              width: 80,
              child: TextField(
                controller: _ctrl,
                enabled: included,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                onChanged: widget.onQtyChanged,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  labelText: item['unit_label']?.toString() ?? 'qty',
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
            const SizedBox(width: 4),

            // Remove
            IconButton(
              onPressed: widget.onRemove,
              icon: Icon(
                Icons.close_rounded,
                size: 18,
                color: Colors.grey[400],
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Add item sheet ─────────────────────────────────────────────────────────────

class _AddItemSheet extends StatefulWidget {
  final void Function(Map<String, dynamic>) onAdd;

  const _AddItemSheet({required this.onAdd});

  @override
  State<_AddItemSheet> createState() => _AddItemSheetState();
}

class _AddItemSheetState extends State<_AddItemSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qtyCtrl = TextEditingController();

  // Product autocomplete
  final _productCtrl = TextEditingController();
  Map<String, dynamic>? _selectedProduct;

  // Dropdowns
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _units = [];
  bool _loading = true;
  Map<String, dynamic>? _selectedSupplier;
  Map<String, dynamic>? _selectedUnit;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final headers = context.read<AuthProvider>().contextHeaders;
    final prov = context.read<PurchaseProvider>();
    final results = await Future.wait([
      prov.fetchSuppliers(headers),
      prov.fetchUnits(headers),
    ]);
    if (mounted) {
      setState(() {
        _suppliers = results[0];
        _units = results[1];
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _productCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  void _onProductSelected(Map<String, dynamic> product) {
    setState(() {
      _selectedProduct = product;
      _productCtrl.text = product['name']?.toString() ?? '';

      // Auto-fill supplier
      final supplierId = product['supplier_id']?.toString();
      if (supplierId != null) {
        _selectedSupplier = _suppliers.firstWhere(
          (s) => s['id']?.toString() == supplierId,
          orElse: () => _selectedSupplier ?? {},
        );
        if ((_selectedSupplier ?? {}).isEmpty) _selectedSupplier = null;
      }

      // Auto-fill unit
      final unitId = product['unit_id']?.toString();
      if (unitId != null) {
        _selectedUnit = _units.firstWhere(
          (u) => u['id']?.toString() == unitId,
          orElse: () => _selectedUnit ?? {},
        );
        if ((_selectedUnit ?? {}).isEmpty) _selectedUnit = null;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _productCtrl.text.trim();
    if (name.isEmpty) return;

    final unitLabel = _selectedUnit != null
        ? (_selectedUnit!['short_name']?.toString().isNotEmpty == true
            ? _selectedUnit!['short_name'].toString()
            : _selectedUnit!['unit']?.toString())
        : null;

    widget.onAdd({
      'product_id': _selectedProduct?['id'],
      'product_name': name,
      'suggested_qty': double.tryParse(_qtyCtrl.text.trim()) ?? 0.0,
      'unit_label': unitLabel,
      'supplier_id': _selectedSupplier?['id'],
      'supplier_name': _selectedSupplier?['name'],
      'current_qty': _selectedProduct?['qty'] ?? 0,
      'included': true,
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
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
            const Text(
              'Add Item',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),

            // ── Product name (autocomplete) ───────────────────────────────
            _ProductAutocomplete(
              controller: _productCtrl,
              onSelected: _onProductSelected,
              deco: _deco('Product Name'),
            ),
            const SizedBox(height: 12),

            // ── Qty + Unit ────────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _qtyCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _deco('Qty'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _loading
                      ? _loadingField('Unit')
                      : DropdownButtonFormField<Map<String, dynamic>>(
                          value: _selectedUnit,
                          decoration: _deco('Unit'),
                          isExpanded: true,
                          hint: Text(
                            'Select unit',
                            style: TextStyle(
                              color: Colors.grey[400],
                              fontSize: 13,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: null,
                              child: Text('None'),
                            ),
                            ..._units.map(
                              (u) => DropdownMenuItem(
                                value: u,
                                child: Text(
                                  [
                                    u['unit']?.toString() ?? '',
                                    if ((u['short_name']?.toString() ?? '')
                                        .isNotEmpty)
                                      '(${u['short_name']})',
                                  ].join(' '),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedUnit = v),
                        ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Supplier ──────────────────────────────────────────────────
            _loading
                ? _loadingField('Supplier (optional)')
                : DropdownButtonFormField<Map<String, dynamic>>(
                    value: _selectedSupplier,
                    decoration: _deco('Supplier (optional)'),
                    isExpanded: true,
                    hint: Text(
                      _suppliers.isEmpty
                          ? 'No suppliers available'
                          : 'Select supplier',
                      style:
                          TextStyle(color: Colors.grey[400], fontSize: 14),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('None'),
                      ),
                      ..._suppliers.map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s['name']?.toString() ?? '—',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _selectedSupplier = v),
                  ),

            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Add Item',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingField(String label) => InputDecorator(
        decoration: _deco(label),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Loading...',
              style: TextStyle(color: Colors.grey[400], fontSize: 14),
            ),
          ],
        ),
      );

  InputDecoration _deco(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      );
}

// ── Product autocomplete ────────────────────────────────────────────────────────

class _ProductAutocomplete extends StatelessWidget {
  final TextEditingController controller;
  final void Function(Map<String, dynamic>) onSelected;
  final InputDecoration deco;

  const _ProductAutocomplete({
    required this.controller,
    required this.onSelected,
    required this.deco,
  });

  @override
  Widget build(BuildContext context) {
    final prov = context.read<PurchaseProvider>();
    final headers = context.read<AuthProvider>().contextHeaders;

    return Autocomplete<Map<String, dynamic>>(
      optionsBuilder: (textValue) async {
        if (textValue.text.trim().isEmpty) return [];
        return prov.fetchProducts(headers, search: textValue.text.trim());
      },
      displayStringForOption: (o) => o['name']?.toString() ?? '',
      onSelected: onSelected,
      fieldViewBuilder: (ctx, fieldCtrl, focusNode, onSubmitted) {
        // Keep external controller in sync
        fieldCtrl.addListener(() {
          if (fieldCtrl.text != controller.text) {
            controller.text = fieldCtrl.text;
          }
        });
        return TextFormField(
          controller: fieldCtrl,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.words,
          decoration: deco,
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Required' : null,
        );
      },
      optionsViewBuilder: (ctx, onOptionSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, i) {
                  final opt = options.elementAt(i);
                  final name = opt['name']?.toString() ?? '';
                  final location = opt['location_name']?.toString();
                  return InkWell(
                    onTap: () => onOptionSelected(opt),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (location != null)
                            Text(
                              location,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
