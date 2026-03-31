import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/UI/homepage/components/scan_item.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/inventory/create_product_provider.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:provider/provider.dart';

class CreateProductScreen extends StatefulWidget {
  /// Pre-fill from a scanned barcode (create flow only).
  final String? initialBarcode;

  /// When non-null the form is in edit mode.
  final Product? initialProduct;

  const CreateProductScreen({
    super.key,
    this.initialBarcode,
    this.initialProduct,
  });

  bool get isEditing => initialProduct != null;

  @override
  State<CreateProductScreen> createState() => _CreateProductScreenState();
}

class _CreateProductScreenState extends State<CreateProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _preparedByCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _qtyAlertCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();

  int? _categoryId;
  int? _locationId;
  int? _storageId;
  int? _unitId;
  int? _supplierId;
  DateTime? _expiryDate;
  DateTime? _defrostDate;
  DateTime? _frozenDate;

  @override
  void initState() {
    super.initState();
    _prefill();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final prov = context.read<CreateProductProvider>();
      prov.loadLookups(auth.contextHeaders).then((_) {
        if (!mounted) return;
        // Auto-select location when creating a new product
        if (!widget.isEditing && _locationId == null) {
          final locs = context.read<CreateProductProvider>().locations;
          final selected = auth.selectedLocation;
          if (selected != null) {
            // Pre-select the user's active location
            final id = int.tryParse(selected['id'].toString());
            if (id != null && locs.any((l) => l['id'].toString() == id.toString())) {
              setState(() => _locationId = id);
            }
          } else if (locs.length == 1) {
            // Only one available — select it automatically
            setState(() => _locationId = int.tryParse(locs.first['id'].toString()));
          }
        }
      });
      if (widget.isEditing) {
        prov.initForEdit(widget.initialProduct!);
      } else {
        prov.resetImages();
      }
    });
  }

  /// Remove HTML tags and decode common entities for plain-text editing.
  String _stripHtml(String html) {
    return html
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  void _prefill() {
    final p = widget.initialProduct;
    if (p != null) {
      _nameCtrl.text = p.name;
      _descCtrl.text = _stripHtml(p.description ?? '');
      _preparedByCtrl.text = p.preparedBy ?? '';
      _qtyCtrl.text = _fmt(p.qty);
      _qtyAlertCtrl.text = _fmt(p.qtyAlert);
      _barcodeCtrl.text = p.barcode ?? '';
      _categoryId = p.categoryId;
      _locationId = p.locationId;
      _storageId = p.storageId;
      _unitId = p.unitId;
      _supplierId = p.supplierId;
      _expiryDate = p.expiry;
      _defrostDate = p.defrostDate;
      _frozenDate = p.frozenDate;
    } else if (widget.initialBarcode != null) {
      _barcodeCtrl.text = widget.initialBarcode!;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _preparedByCtrl.dispose();
    _qtyCtrl.dispose();
    _qtyAlertCtrl.dispose();
    _barcodeCtrl.dispose();
    super.dispose();
  }

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  Future<void> _pickDate({required bool isExpiry}) async {
    final now = DateTime.now();
    final initial = isExpiry
        ? (_expiryDate ?? now.add(const Duration(days: 30)))
        : (_defrostDate ?? now);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _defrostDate = picked;
        }
      });
    }
  }

  Future<void> _scanBarcode() async {
    context.read<ScanController>().clear();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScanItem()),
    );
    if (!mounted) return;
    final raw = context.read<ScanController>().barcode?.rawValue;
    if (raw != null) setState(() => _barcodeCtrl.text = raw);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<AuthProvider>();
    final provider = context.read<CreateProductProvider>();

    final data = <String, dynamic>{
      'name': _nameCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'category_id': _categoryId,
      'location_id': _locationId,
      'storage_id': _storageId,
      'unit_id': _unitId,
      'prepared_by': _preparedByCtrl.text.trim(),
      'qty': double.tryParse(_qtyCtrl.text) ?? 0,
      'qty_alert': double.tryParse(_qtyAlertCtrl.text) ?? 0,
      if (_expiryDate != null)
        'expiry': DateFormat('yyyy-MM-dd').format(_expiryDate!),
      if (_defrostDate != null)
        'defrost_date': DateFormat('yyyy-MM-dd').format(_defrostDate!),
      if (_frozenDate != null)
        'frozen_date': DateFormat('yyyy-MM-dd').format(_frozenDate!),
      if (_supplierId != null) 'supplier_id': _supplierId,
      if (_barcodeCtrl.text.isNotEmpty) 'barcode': _barcodeCtrl.text.trim(),
    };

    final bool ok;
    if (widget.isEditing) {
      ok = await provider.update(
          widget.initialProduct!.id, auth.contextHeaders, data);
    } else {
      ok = await provider.save(auth.contextHeaders, data);
    }

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditing
              ? 'Product updated successfully'
              : 'Product created successfully'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.saveError ?? 'Failed to save product'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CreateProductProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit Product' : 'New Product'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (provider.isSaving)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            )
          else
            TextButton(
              onPressed: _submit,
              child: const Text(
                'Save',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
        ],
      ),
      body: provider.isLoadingLookups
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                children: [
                  // ── Photos ───────────────────────────────────────────────
                  _sectionLabel('Photos'),
                  _ImagePickerSection(
                    onPickImages: (source) => provider.addImages(source),
                  ),

                  // ── Basic Info ───────────────────────────────────────────
                  const SizedBox(height: 20),
                  _sectionLabel('Basic Information'),
                  TextFormField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Product Name'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _descCtrl,
                    minLines: 2,
                    maxLines: 4,
                    decoration: _dec('Description (optional)'),
                  ),

                  // ── Classification ───────────────────────────────────────
                  const SizedBox(height: 20),
                  _sectionLabel('Classification'),
                  _DropdownWithAdd(
                    label: 'Category',
                    items: provider.categories,
                    value: _categoryId,
                    nameOf: (i) => i['name']?.toString() ?? '',
                    onChanged: (v) => setState(() => _categoryId = v),
                    onAdd: () async {
                      final auth = context.read<AuthProvider>();
                      final result = await _showAddDialog(
                        context,
                        title: 'Add Category',
                        fields: [_FieldDef(label: 'Category Name')],
                      );
                      if (result == null || !mounted) return;
                      final item = await provider.addCategory(
                          auth.contextHeaders, result[0]);
                      if (item != null && mounted) {
                        setState(() => _categoryId =
                            int.tryParse(item['id'].toString()));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _DropdownWithAdd(
                    label: 'Location',
                    items: provider.locations,
                    value: _locationId,
                    nameOf: (i) =>
                        i['location']?.toString() ??
                        i['name']?.toString() ??
                        '',
                    onChanged: (v) => setState(() => _locationId = v),
                    onAdd: () async {
                      final auth = context.read<AuthProvider>();
                      final result = await _showAddDialog(
                        context,
                        title: 'Add Location',
                        fields: [_FieldDef(label: 'Location Name')],
                      );
                      if (result == null || !mounted) return;
                      final item = await provider.addLocation(
                          auth.contextHeaders, result[0]);
                      if (item != null && mounted) {
                        setState(() => _locationId =
                            int.tryParse(item['id'].toString()));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _DropdownWithAdd(
                    label: 'Storage',
                    items: provider.storages,
                    value: _storageId,
                    nameOf: (i) => i['name']?.toString() ?? '',
                    onChanged: (v) => setState(() => _storageId = v),
                    onAdd: () async {
                      final auth = context.read<AuthProvider>();
                      final result = await _showAddDialog(
                        context,
                        title: 'Add Storage',
                        fields: [_FieldDef(label: 'Storage Name')],
                      );
                      if (result == null || !mounted) return;
                      final item = await provider.addStorage(
                          auth.contextHeaders, result[0]);
                      if (item != null && mounted) {
                        setState(() => _storageId =
                            int.tryParse(item['id'].toString()));
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  _DropdownWithAdd(
                    label: 'Unit',
                    items: provider.units,
                    value: _unitId,
                    nameOf: (i) {
                      final name =
                          i['unit']?.toString() ?? i['name']?.toString() ?? '';
                      final short = i['short_name']?.toString();
                      return short != null && short.isNotEmpty
                          ? '$name ($short)'
                          : name;
                    },
                    onChanged: (v) => setState(() => _unitId = v),
                    onAdd: () async {
                      final auth = context.read<AuthProvider>();
                      final result = await _showAddDialog(
                        context,
                        title: 'Add Unit',
                        fields: [
                          _FieldDef(label: 'Unit Name'),
                          _FieldDef(
                              label: 'Short Name (e.g. kg, pcs)',
                              required: false),
                        ],
                      );
                      if (result == null || !mounted) return;
                      final item = await provider.addUnit(
                          auth.contextHeaders, result[0], result[1]);
                      if (item != null && mounted) {
                        setState(() =>
                            _unitId = int.tryParse(item['id'].toString()));
                      }
                    },
                  ),

                  // ── Quantities ───────────────────────────────────────────
                  const SizedBox(height: 20),
                  _sectionLabel('Quantities'),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: _dec('Quantity'),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (double.tryParse(v) == null) return 'Invalid';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _qtyAlertCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: _dec('Alert Threshold'),
                          validator: (v) {
                            if (v == null || v.isEmpty) return 'Required';
                            if (double.tryParse(v) == null) return 'Invalid';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _preparedByCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Prepared By'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),

                  // ── Dates ────────────────────────────────────────────────
                  const SizedBox(height: 20),
                  _sectionLabel('Dates'),
                  Row(
                    children: [
                      Expanded(
                        child: _DateField(
                          label: 'Expiry Date',
                          date: _expiryDate,
                          onTap: () => _pickDate(isExpiry: true),
                          onClear: () => setState(() => _expiryDate = null),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _DateField(
                          label: 'Defrost Date',
                          date: _defrostDate,
                          onTap: () => _pickDate(isExpiry: false),
                          onClear: () => setState(() => _defrostDate = null),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _DateField(
                    label: 'Frozen Date (optional)',
                    date: _frozenDate,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _frozenDate ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setState(() => _frozenDate = picked);
                      }
                    },
                    onClear: () => setState(() => _frozenDate = null),
                  ),

                  // ── Additional ───────────────────────────────────────────
                  const SizedBox(height: 20),
                  _sectionLabel('Additional'),
                  DropdownButtonFormField<int>(
                    value: _supplierId,
                    isExpanded: true,
                    decoration: _dec('Supplier (optional)'),
                    items: [
                      const DropdownMenuItem<int>(
                        value: null,
                        child: Text('None', style: TextStyle(color: Colors.grey)),
                      ),
                      ...provider.suppliers.map((item) {
                        final id = int.tryParse(item['id'].toString()) ?? 0;
                        return DropdownMenuItem<int>(
                          value: id,
                          child: Text(
                            item['name']?.toString() ?? '',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (v) => setState(() => _supplierId = v),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _barcodeCtrl,
                    decoration: _dec('Barcode / QR (optional)').copyWith(
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                        tooltip: 'Scan',
                        onPressed: _scanBarcode,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Colors.grey[500],
            letterSpacing: 1.1,
          ),
        ),
      );

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      );

  /// Opens a dialog to create a new lookup entry.
  /// Returns a list of field values in order, or null if cancelled.
  Future<List<String>?> _showAddDialog(
    BuildContext context, {
    required String title,
    required List<_FieldDef> fields,
  }) {
    return showDialog<List<String>>(
      context: context,
      builder: (ctx) => _AddLookupDialog(title: title, fields: fields),
    );
  }
}

// ── Field definition for the add dialog ───────────────────────────────────────

class _FieldDef {
  final String label;
  final bool required;
  const _FieldDef({required this.label, this.required = true});
}

// ── Dropdown + add button ──────────────────────────────────────────────────────

class _DropdownWithAdd extends StatelessWidget {
  final String label;
  final List<Map<String, dynamic>> items;
  final int? value;
  final String Function(Map<String, dynamic>) nameOf;
  final void Function(int?) onChanged;
  final VoidCallback onAdd;
  final bool required;

  const _DropdownWithAdd({
    required this.label,
    required this.items,
    required this.value,
    required this.nameOf,
    required this.onChanged,
    required this.onAdd,
    this.required = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            value: value,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: label,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 14),
            ),
            items: [
              if (!required)
                const DropdownMenuItem<int>(
                  value: null,
                  child: Text('None', style: TextStyle(color: Colors.grey)),
                ),
              ...items.map((item) {
                final id = int.tryParse(item['id'].toString()) ?? 0;
                return DropdownMenuItem<int>(
                  value: id,
                  child: Text(nameOf(item), overflow: TextOverflow.ellipsis),
                );
              }),
            ],
            onChanged: onChanged,
            validator: required ? (v) => v == null ? 'Required' : null : null,
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Tooltip(
            message: 'Add $label',
            child: InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  border: Border.all(color: primaryColor.withValues(alpha: 0.5)),
                  borderRadius: BorderRadius.circular(8),
                  color: primaryColor.withValues(alpha: 0.05),
                ),
                child: const Icon(Icons.add_rounded,
                    color: primaryColor, size: 22),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Add lookup dialog ──────────────────────────────────────────────────────────

class _AddLookupDialog extends StatefulWidget {
  final String title;
  final List<_FieldDef> fields;

  const _AddLookupDialog({required this.title, required this.fields});

  @override
  State<_AddLookupDialog> createState() => _AddLookupDialogState();
}

class _AddLookupDialogState extends State<_AddLookupDialog> {
  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _ctrls;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _ctrls = widget.fields
        .map((_) => TextEditingController())
        .toList();
  }

  @override
  void dispose() {
    for (final c in _ctrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    Navigator.pop(
      context,
      _ctrls.map((c) => c.text.trim()).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.add_rounded, color: primaryColor, size: 18),
          ),
          const SizedBox(width: 10),
          Text(widget.title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < widget.fields.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              TextFormField(
                controller: _ctrls[i],
                autofocus: i == 0,
                textCapitalization: TextCapitalization.words,
                textInputAction: i < widget.fields.length - 1
                    ? TextInputAction.next
                    : TextInputAction.done,
                onFieldSubmitted: i < widget.fields.length - 1
                    ? null
                    : (_) => _submit(),
                validator: widget.fields[i].required
                    ? (v) => v == null || v.trim().isEmpty ? 'Required' : null
                    : null,
                decoration: InputDecoration(
                  labelText: widget.fields[i].label,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10)),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  isDense: true,
                ),
              ),
            ],
          ],
        ),
      ),
      actionsPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child:
              const Text('Cancel', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          onPressed: _saving ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8)),
            elevation: 0,
          ),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

// ── Image source bottom sheet ─────────────────────────────────────────────────

void _showImageSourceSheet(
  BuildContext context,
  Future<void> Function(ImageSource) onPick,
) {
  showModalBottomSheet(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded, color: primaryColor),
              title: const Text('Take Photo'),
              subtitle: const Text('One at a time'),
              onTap: () {
                Navigator.pop(context);
                onPick(ImageSource.camera);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.photo_library_rounded, color: primaryColor),
              title: const Text('Choose from Gallery'),
              subtitle: const Text('Select multiple at once'),
              onTap: () {
                Navigator.pop(context);
                onPick(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

// ── Image picker section ──────────────────────────────────────────────────────

class _ImagePickerSection extends StatelessWidget {
  final Future<void> Function(ImageSource) onPickImages;

  const _ImagePickerSection({required this.onPickImages});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CreateProductProvider>();
    final existing = provider.existingImageUrls;
    final local = provider.images;
    final canAdd = provider.canAddMore;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 110,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              // Existing server images
              for (int i = 0; i < existing.length; i++) ...[
                _ExistingImageThumb(
                  url: existing[i],
                  onRemove: () => provider.removeExistingImage(i),
                ),
                const SizedBox(width: 10),
              ],
              // Newly picked local images
              for (int i = 0; i < local.length; i++) ...[
                _NewImageThumb(
                  entry: local[i],
                  onRemove: () => provider.removeNewImage(i),
                ),
                const SizedBox(width: 10),
              ],
              // Add button
              if (canAdd)
                _AddImageButton(
                  onTap: () => _showImageSourceSheet(context, onPickImages),
                  remaining:
                      CreateProductProvider.maxImages - provider.totalImageCount,
                ),
            ],
          ),
        ),
        if (local.any((e) => e.error != null)) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  size: 13, color: Colors.orange[700]),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${local.where((e) => e.error != null).length} photo(s) failed to upload. '
                  'You can still save without them.',
                  style: TextStyle(fontSize: 11, color: Colors.orange[700]),
                ),
              ),
            ],
          ),
        ],
        if (provider.totalImageCount > 0) ...[
          const SizedBox(height: 6),
          Text(
            '${provider.totalImageCount} / ${CreateProductProvider.maxImages} photos'
            ' · ${provider.allImageUrls.length} ready',
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
        ],
      ],
    );
  }
}

// ── Existing (network) image thumbnail ───────────────────────────────────────

class _ExistingImageThumb extends StatelessWidget {
  final String url;
  final VoidCallback onRemove;

  const _ExistingImageThumb({required this.url, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              url,
              width: 100,
              height: 100,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) => progress == null
                  ? child
                  : Container(
                      width: 100,
                      height: 100,
                      color: Colors.grey[200],
                      child: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
              errorBuilder: (_, __, ___) => Container(
                width: 100,
                height: 100,
                color: Colors.grey[200],
                child: const Icon(Icons.broken_image_outlined, color: Colors.grey),
              ),
            ),
          ),
          // Saved badge
          Positioned(
            bottom: 5,
            left: 5,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Colors.blue[600],
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_done_rounded,
                  size: 10, color: Colors.white),
            ),
          ),
          // Remove button
          Positioned(
            top: -6,
            right: -6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── New (local) image thumbnail ───────────────────────────────────────────────

class _NewImageThumb extends StatelessWidget {
  final ImageEntry entry;
  final VoidCallback onRemove;

  const _NewImageThumb({required this.entry, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              File(entry.localPath),
              width: 100,
              height: 100,
              fit: BoxFit.cover,
            ),
          ),
          if (entry.isUploading)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 100,
                height: 100,
                color: Colors.black45,
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.5),
                  ),
                ),
              ),
            ),
          if (!entry.isUploading)
            Positioned(
              bottom: 5,
              left: 5,
              child: entry.error != null
                  ? Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.close,
                          size: 10, color: Colors.white),
                    )
                  : Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                          color: Colors.green[600], shape: BoxShape.circle),
                      child: const Icon(Icons.check,
                          size: 10, color: Colors.white),
                    ),
            ),
          Positioned(
            top: -6,
            right: -6,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.black87,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: const Icon(Icons.close, size: 12, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Add button ────────────────────────────────────────────────────────────────

class _AddImageButton extends StatelessWidget {
  final VoidCallback onTap;
  final int remaining;

  const _AddImageButton({required this.onTap, required this.remaining});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 30, color: Colors.grey[400]),
            const SizedBox(height: 4),
            Text('Add Photo',
                style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            Text('$remaining left',
                style: TextStyle(fontSize: 10, color: Colors.grey[400])),
          ],
        ),
      ),
    );
  }
}

// ── Date field ────────────────────────────────────────────────────────────────

class _DateField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          suffixIcon: date != null
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: onClear,
                )
              : const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          date != null
              ? DateFormat('dd MMM yyyy').format(date!)
              : 'Select date',
          style: TextStyle(
            color: date != null ? Colors.black87 : Colors.grey[500],
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
