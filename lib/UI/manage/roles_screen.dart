import 'package:flutter/material.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/roles_provider.dart';
import 'package:provider/provider.dart';

class RolesScreen extends StatefulWidget {
  const RolesScreen({super.key});

  @override
  State<RolesScreen> createState() => _RolesScreenState();
}

class _RolesScreenState extends State<RolesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    final headers = context.read<AuthProvider>().contextHeaders;
    context.read<RolesProvider>().fetchRoles(headers);
  }

  void _openForm({Map<String, dynamic>? role}) {
    final headers = context.read<AuthProvider>().contextHeaders;
    // pre-load permissions before showing the sheet
    context.read<RolesProvider>().fetchPermissions(headers);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<RolesProvider>(),
        child: _RoleFormSheet(
          existing: role,
          onSave: (name, status, permIds) async {
            final prov = context.read<RolesProvider>();
            final bool ok;
            if (role == null) {
              ok = await prov.createRole(
                headers,
                name: name,
                status: status,
                permissionIds: permIds,
              );
            } else {
              final id = int.parse(role['id'].toString());
              ok = await prov.updateRole(
                id,
                headers,
                name: name,
                status: status,
                permissionIds: permIds,
              );
            }
            if (ok && mounted) {
              Navigator.pop(context);
              _load();
            }
            return ok;
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> role) async {
    final name = role['role']?.toString() ?? 'this role';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Role'),
        content: Text('Delete "$name"? Users assigned this role will lose it.'),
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
      final id = int.parse(role['id'].toString());
      final headers = context.read<AuthProvider>().contextHeaders;
      final ok = await context.read<RolesProvider>().deleteRole(id, headers);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.read<RolesProvider>().saveError ?? 'Failed to delete',
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<RolesProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Roles & Permissions'),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add_rounded),
      ),
      body: _buildBody(prov),
    );
  }

  Widget _buildBody(RolesProvider prov) {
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

    if (prov.roles.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shield_outlined, size: 56, color: Colors.grey[300]),
            const SizedBox(height: 12),
            Text(
              'No roles yet',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _openForm(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Role'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: prov.roles.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (_, i) => _RoleCard(
          role: prov.roles[i],
          onEdit: () => _openForm(role: prov.roles[i]),
          onDelete: () => _confirmDelete(prov.roles[i]),
        ),
      ),
    );
  }
}

// ── Role card ─────────────────────────────────────────────────────────────────

class _RoleCard extends StatelessWidget {
  final Map<String, dynamic> role;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RoleCard({
    required this.role,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final name = role['role']?.toString() ?? '—';
    final isActive = role['status'] == true || role['status'] == 1;
    final perms = role['permissions'] as List? ?? [];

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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.shield_outlined,
            color: Theme.of(context).primaryColor,
            size: 20,
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              // Status chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.green.withValues(alpha: 0.12)
                      : Colors.grey.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.green[700] : Colors.grey[600],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${perms.length} permission${perms.length == 1 ? '' : 's'}',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.edit_outlined, size: 18, color: Colors.grey[600]),
              tooltip: 'Edit',
              onPressed: onEdit,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
              tooltip: 'Delete',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Role form sheet ───────────────────────────────────────────────────────────

class _RoleFormSheet extends StatefulWidget {
  final Map<String, dynamic>? existing;
  final Future<bool> Function(String name, bool status, List<int> permIds)
  onSave;

  const _RoleFormSheet({this.existing, required this.onSave});

  @override
  State<_RoleFormSheet> createState() => _RoleFormSheetState();
}

class _RoleFormSheetState extends State<_RoleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late bool _status;
  late Set<int> _selectedPermIds;
  bool _saving = false;
  String? _error;

  bool get isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(
      text: widget.existing?['role']?.toString() ?? '',
    );
    _status =
        widget.existing?['status'] == true ||
        widget.existing?['status'] == 1 ||
        widget.existing == null; // default active for new roles

    // pre-fill existing permissions
    final existingPerms =
        (widget.existing?['permissions'] as List? ?? [])
            .map((p) => p is Map ? int.tryParse(p['id'].toString()) ?? 0 : 0)
            .where((id) => id != 0)
            .toSet();
    _selectedPermIds = existingPerms;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final ok = await widget.onSave(
      _nameCtrl.text.trim(),
      _status,
      _selectedPermIds.toList(),
    );

    if (!ok && mounted) {
      final err = context.read<RolesProvider>().saveError;
      setState(() {
        _saving = false;
        _error = err ?? 'Failed to save. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<RolesProvider>();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          children: [
            // ── Handle + title ─────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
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
                  Text(
                    isEditing ? 'Edit Role' : 'New Role',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Scrollable form body ───────────────────────────────────────
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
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

                    // Role name
                    TextFormField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: 'Role Name',
                        hintText: 'e.g. Chef, Cashier',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: Theme.of(context).primaryColor,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty)
                              ? 'Role name is required'
                              : null,
                    ),

                    const SizedBox(height: 16),

                    // Status toggle
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.toggle_on_outlined,
                            size: 20,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Active',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Switch(
                            value: _status,
                            onChanged: (v) => setState(() => _status = v),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Permissions
                    Row(
                      children: [
                        const Text(
                          'PERMISSIONS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.grey,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).primaryColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${_selectedPermIds.length} selected',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    if (prov.isLoadingPermissions)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (prov.permissionsGrouped.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No permissions available.',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 13,
                          ),
                        ),
                      )
                    else
                      ...prov.permissionsGrouped.entries.map(
                        (entry) => _PermissionGroup(
                          group: entry.key,
                          permissions: entry.value,
                          selectedIds: _selectedPermIds,
                          onToggle: (id, checked) => setState(() {
                            checked
                                ? _selectedPermIds.add(id)
                                : _selectedPermIds.remove(id);
                          }),
                          onSelectAll: (ids) => setState(
                            () => _selectedPermIds.addAll(ids),
                          ),
                          onDeselectAll: (ids) => setState(
                            () => _selectedPermIds.removeAll(ids),
                          ),
                        ),
                      ),

                    const SizedBox(height: 24),

                    // Save button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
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
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : Text(
                                isEditing ? 'Save Changes' : 'Create Role',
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
            ),
          ],
        ),
      ),
    );
  }
}

// ── Permission group (collapsible) ────────────────────────────────────────────

class _PermissionGroup extends StatefulWidget {
  final String group;
  final List<Map<String, dynamic>> permissions;
  final Set<int> selectedIds;
  final void Function(int id, bool checked) onToggle;
  final void Function(List<int> ids) onSelectAll;
  final void Function(List<int> ids) onDeselectAll;

  const _PermissionGroup({
    required this.group,
    required this.permissions,
    required this.selectedIds,
    required this.onToggle,
    required this.onSelectAll,
    required this.onDeselectAll,
  });

  @override
  State<_PermissionGroup> createState() => _PermissionGroupState();
}

class _PermissionGroupState extends State<_PermissionGroup> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final ids =
        widget.permissions
            .map((p) => int.tryParse(p['id'].toString()) ?? 0)
            .where((id) => id != 0)
            .toList();
    final allSelected = ids.every((id) => widget.selectedIds.contains(id));
    final someSelected =
        !allSelected && ids.any((id) => widget.selectedIds.contains(id));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Group header
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.vertical(
              top: const Radius.circular(10),
              bottom: _expanded ? Radius.zero : const Radius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Checkbox(
                    value: allSelected ? true : (someSelected ? null : false),
                    tristate: true,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (_) {
                      if (allSelected) {
                        widget.onDeselectAll(ids);
                      } else {
                        widget.onSelectAll(ids);
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      widget.group.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  Text(
                    '${ids.where((id) => widget.selectedIds.contains(id)).length}/${ids.length}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: Colors.grey[400],
                  ),
                ],
              ),
            ),
          ),

          // Permission rows
          if (_expanded) ...[
            const Divider(height: 1),
            ...widget.permissions.map((perm) {
              final id = int.tryParse(perm['id'].toString()) ?? 0;
              final label =
                  perm['label']?.toString() ??
                  perm['name']?.toString() ??
                  '—';
              final isChecked = widget.selectedIds.contains(id);

              return CheckboxListTile(
                value: isChecked,
                onChanged: (v) => widget.onToggle(id, v ?? false),
                activeColor: Theme.of(context).primaryColor,
                title: Text(label, style: const TextStyle(fontSize: 13)),
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
              );
            }),
          ],
        ],
      ),
    );
  }
}
