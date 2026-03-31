import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/manage_provider.dart';
import 'package:provider/provider.dart';

// ── Config ─────────────────────────────────────────────────────────────────────

class FieldConfig {
  final String key;
  final String label;
  final bool required;
  final TextInputType keyboardType;

  const FieldConfig({
    required this.key,
    required this.label,
    this.required = true,
    this.keyboardType = TextInputType.text,
  });
}

class ManageConfig {
  /// Screen title (plural), e.g. "Categories"
  final String title;

  /// Singular form used in form sheet headings, e.g. "Category"
  final String singular;

  /// API endpoint segment, e.g. "categories"
  final String endpoint;

  /// Icon shown per item
  final IconData icon;

  /// Field key used as primary display text, e.g. "name" or "location"
  final String nameField;

  /// Optional field key shown as subtitle
  final String? subtitleField;

  /// Form fields shown in add/edit dialog
  final List<FieldConfig> fields;

  /// When true, only admins can add / edit / delete
  final bool adminOnlyWrite;

  /// FK field name on the products table, e.g. "category_id".
  /// When set, deleting checks for products using this item first.
  final String? productFkField;

  const ManageConfig({
    required this.title,
    required this.singular,
    required this.endpoint,
    required this.icon,
    required this.nameField,
    required this.fields,
    this.subtitleField,
    this.adminOnlyWrite = false,
    this.productFkField,
  });
}

// ── Pre-built configs ──────────────────────────────────────────────────────────

final categoriesConfig = ManageConfig(
  title: 'Categories',
  singular: 'Category',
  endpoint: 'categories',
  icon: Icons.category_outlined,
  nameField: 'name',
  fields: [FieldConfig(key: 'name', label: 'Category Name')],
  adminOnlyWrite: true,
  productFkField: 'category_id',
);

final locationsConfig = ManageConfig(
  title: 'Locations',
  singular: 'Location',
  endpoint: 'locations',
  icon: Icons.location_on_outlined,
  nameField: 'location',
  fields: [FieldConfig(key: 'location', label: 'Location Name')],
  adminOnlyWrite: true,
  productFkField: 'location_id',
);

final storagesConfig = ManageConfig(
  title: 'Storage',
  singular: 'Storage',
  endpoint: 'storages',
  icon: Icons.shelves,
  nameField: 'name',
  fields: [FieldConfig(key: 'name', label: 'Storage Name')],
  adminOnlyWrite: true,
  productFkField: 'storage_id',
);

final unitsConfig = ManageConfig(
  title: 'Units',
  singular: 'Unit',
  endpoint: 'units',
  icon: Icons.straighten_rounded,
  nameField: 'unit',
  subtitleField: 'short_name',
  fields: [
    FieldConfig(key: 'unit', label: 'Unit Name'),
    FieldConfig(
      key: 'short_name',
      label: 'Abbreviation (e.g. kg, pcs)',
      required: false,
    ),
  ],
  adminOnlyWrite: true,
  productFkField: 'unit_id',
);

final suppliersConfig = ManageConfig(
  title: 'Suppliers',
  singular: 'Supplier',
  endpoint: 'suppliers',
  icon: Icons.business_outlined,
  nameField: 'name',
  subtitleField: 'email',
  fields: [
    FieldConfig(key: 'name', label: 'Supplier Name'),
    FieldConfig(
      key: 'email',
      label: 'Email',
      required: false,
      keyboardType: TextInputType.emailAddress,
    ),
    FieldConfig(
      key: 'phone',
      label: 'Phone',
      required: false,
      keyboardType: TextInputType.phone,
    ),
    FieldConfig(key: 'address', label: 'Address', required: false),
  ],
  adminOnlyWrite: true,
);

// ── Screen ─────────────────────────────────────────────────────────────────────

class ManageListScreen extends StatefulWidget {
  final ManageConfig config;

  const ManageListScreen({super.key, required this.config});

  @override
  State<ManageListScreen> createState() => _ManageListScreenState();
}

class _ManageListScreenState extends State<ManageListScreen> {
  ManageConfig get cfg => widget.config;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    final headers = context.read<AuthProvider>().contextHeaders;
    context.read<ManageProvider>().fetchItems(cfg.endpoint, headers);
  }

  bool get _canWrite {
    final auth = context.read<AuthProvider>();
    return cfg.adminOnlyWrite ? auth.isAdmin : true;
  }

  String _displayName(Map<String, dynamic> item) =>
      item[cfg.nameField]?.toString() ?? '—';

  String? _displaySubtitle(Map<String, dynamic> item) =>
      cfg.subtitleField != null ? item[cfg.subtitleField]?.toString() : null;

  void _showForm({Map<String, dynamic>? item}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ManageFormSheet(
        config: cfg,
        existing: item,
        onSave: (data) async {
          final headers = context.read<AuthProvider>().contextHeaders;
          final prov = context.read<ManageProvider>();
          final bool ok;
          if (item == null) {
            ok = await prov.create(cfg.endpoint, headers, data);
          } else {
            final id = int.parse(item['id'].toString());
            ok = await prov.update(cfg.endpoint, id, headers, data);
          }
          if (ok && mounted) {
            Navigator.pop(context);
            _load();
          }
          return ok;
        },
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final name = _displayName(item);
    final id = int.parse(item['id'].toString());
    final headers = context.read<AuthProvider>().contextHeaders;
    final prov = context.read<ManageProvider>();

    // If this config tracks a product FK, check usage first
    if (cfg.productFkField != null) {
      // Show a loading indicator while checking
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      final usedBy = await prov.fetchProductsUsing(
        cfg.productFkField!,
        id,
        headers,
      );

      if (!mounted) return;
      Navigator.pop(context); // close loading

      if (usedBy.isNotEmpty) {
        await showDialog(
          context: context,
          builder: (_) => _UsedByDialog(
            itemName: name,
            singular: cfg.singular,
            productNames: usedBy,
          ),
        );
        return; // block delete
      }
    }

    // No products using it — show normal confirm
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete'),
        content: Text('Delete "$name"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await prov.delete(cfg.endpoint, id, headers);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(prov.saveError ?? 'Failed to delete'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<ManageProvider>();
    final canWrite = _canWrite;

    return Scaffold(
      appBar: AppBar(
        title: Text(cfg.title),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButton: canWrite
          ? FloatingActionButton(
              onPressed: () => _showForm(),
              child: const Icon(Icons.add_rounded),
            )
          : null,
      body: _buildBody(prov, canWrite),
    );
  }

  Widget _buildBody(ManageProvider prov, bool canWrite) {
    if (prov.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (prov.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(
              prov.error!,
              style: TextStyle(color: Colors.grey[600]),
              textAlign: TextAlign.center,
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

    if (prov.items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(cfg.icon, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'No ${cfg.singular.toLowerCase()} yet',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
            if (canWrite) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => _showForm(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text('Add ${cfg.singular}'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(appPadding),
        itemCount: prov.items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) {
          final item = prov.items[i];
          final subtitle = _displaySubtitle(item);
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
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  cfg.icon,
                  color: Theme.of(context).primaryColor,
                  size: 20,
                ),
              ),
              title: Text(
                _displayName(item),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              subtitle: subtitle != null && subtitle.isNotEmpty
                  ? Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                    )
                  : null,
              trailing: canWrite
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: Colors.grey[600],
                          ),
                          tooltip: 'Edit',
                          onPressed: () => _showForm(item: item),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          tooltip: 'Delete',
                          onPressed: () => _confirmDelete(item),
                        ),
                      ],
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

// ── Used-by warning dialog ────────────────────────────────────────────────────

class _UsedByDialog extends StatelessWidget {
  final String itemName;
  final String singular;
  final List<String> productNames;

  const _UsedByDialog({
    required this.itemName,
    required this.singular,
    required this.productNames,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      title: Row(
        children: [
          Icon(Icons.block_rounded, color: Colors.red.shade600, size: 22),
          const SizedBox(width: 8),
          const Text('Cannot Delete'),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 340),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Text(
                '"$itemName" is used by ${productNames.length} '
                '${productNames.length == 1 ? 'product' : 'products'} and cannot be deleted.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.red.shade800,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'PRODUCTS USING THIS ${singular.toUpperCase()}',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.grey[500],
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < productNames.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 28),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 14,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                productNames[i],
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Reassign or remove these products first, then try again.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

// ── Add / Edit bottom sheet ────────────────────────────────────────────────────

class _ManageFormSheet extends StatefulWidget {
  final ManageConfig config;
  final Map<String, dynamic>? existing;
  final Future<bool> Function(Map<String, dynamic>) onSave;

  const _ManageFormSheet({
    required this.config,
    required this.onSave,
    this.existing,
  });

  @override
  State<_ManageFormSheet> createState() => _ManageFormSheetState();
}

class _ManageFormSheetState extends State<_ManageFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;
  String? _error;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final f in widget.config.fields)
        f.key: TextEditingController(
          text: widget.existing?[f.key]?.toString() ?? '',
        ),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final data = {
      for (final f in widget.config.fields)
        if (_controllers[f.key]!.text.trim().isNotEmpty)
          f.key: _controllers[f.key]!.text.trim(),
    };

    final ok = await widget.onSave(data);
    if (!ok && mounted) {
      final err = context.read<ManageProvider>().saveError;
      setState(() {
        _saving = false;
        _error = err ?? 'Failed to save. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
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

            Text(
              isEditing
                  ? 'Edit ${widget.config.singular}'
                  : 'Add ${widget.config.singular}',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 20),

            // Error banner
            if (_error != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 16,
                      color: Colors.red.shade700,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Form fields
            for (int i = 0; i < widget.config.fields.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _buildField(context, widget.config.fields[i]),
            ],

            const SizedBox(height: 24),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        isEditing ? 'Save Changes' : 'Add',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, FieldConfig field) {
    return TextFormField(
      controller: _controllers[field.key],
      keyboardType: field.keyboardType,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: field.label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      validator: field.required
          ? (v) => (v == null || v.trim().isEmpty)
                ? '${field.label} is required'
                : null
          : null,
    );
  }
}
