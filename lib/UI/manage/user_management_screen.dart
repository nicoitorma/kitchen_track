import 'package:flutter/material.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/user_management_provider.dart';
import 'package:provider/provider.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    context.read<UserManagementProvider>().fetchAll(
      context.read<AuthProvider>().contextHeaders,
    );
  }

  Map<String, String> get _headers =>
      context.read<AuthProvider>().contextHeaders;

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<UserManagementProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSheet(prov),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add User'),
      ),
      body: _buildBody(prov),
    );
  }

  Widget _buildBody(UserManagementProvider prov) {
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

    if (prov.users.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_outline_rounded,
              size: 56,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'No users yet',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAddSheet(prov),
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Add User'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _load(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: prov.users.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _UserCard(
          user: prov.users[i],
          onTap: () => _showEditSheet(prov, prov.users[i]),
        ),
      ),
    );
  }

  // ── Add user sheet ──────────────────────────────────────────────────────────

  void _showAddSheet(UserManagementProvider prov) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddUserSheet(
        roles: prov.roles,
        locations: prov.locations,
        sections: prov.sections,
        onSave: (invCode, roleId, locationIds, sectionIds) async {
          final ok = await prov.addUser(
            _headers,
            invCode: invCode,
            roleId: roleId,
            locationIds: locationIds,
            sectionIds: sectionIds,
          );
          if (ok && mounted) Navigator.pop(context);
          return ok;
        },
        errorGetter: () => prov.saveError,
      ),
    );
  }

  // ── Edit user sheet ─────────────────────────────────────────────────────────

  void _showEditSheet(UserManagementProvider prov, Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditUserSheet(
        user: user,
        roles: prov.roles,
        locations: prov.locations,
        sections: prov.sections,
        onSave: (roleId, locationIds, sectionIds) async {
          final id = int.parse(user['id'].toString());
          final ok = await prov.updateUser(
            _headers,
            id,
            roleId: roleId,
            locationIds: locationIds,
            sectionIds: sectionIds,
          );
          if (ok && mounted) Navigator.pop(context);
          return ok;
        },
        onDelete: () async {
          final id = int.parse(user['id'].toString());
          final confirmed = await _confirmDelete(user);
          if (!confirmed) return;
          final ok = await prov.deleteUser(_headers, id);
          if (mounted) {
            Navigator.pop(context);
            if (!ok) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(prov.saveError ?? 'Failed to remove user'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
        },
        errorGetter: () => prov.saveError,
      ),
    );
  }

  Future<bool> _confirmDelete(Map<String, dynamic> user) async {
    final name = user['name']?.toString() ?? 'this user';
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Remove User'),
            content: Text(
              'Remove "$name" from this establishment? This cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  'Remove',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }
}

// ── User card ──────────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final VoidCallback onTap;

  const _UserCard({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = user['name']?.toString() ?? '—';
    final email = user['email']?.toString() ?? '';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final roles = _extractList(user['roles'])
        .map((r) => r['role']?.toString() ?? r['name']?.toString() ?? '')
        .where((r) => r.isNotEmpty)
        .toList();

    final locList = _extractList(user['locations'])
        .map((l) => l['location']?.toString() ?? l['name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final secList = _extractList(user['sections'])
        .map((s) => s['name']?.toString() ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                radius: 22,
                backgroundColor: Theme.of(
                  context,
                ).primaryColor.withValues(alpha: 0.12),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + role badge
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (roles.isNotEmpty) _RoleBadge(role: roles.first),
                      ],
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                    if (locList.isNotEmpty || secList.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          for (final loc in locList)
                            _InfoChip(
                              icon: Icons.location_on_outlined,
                              label: loc,
                              color: Theme.of(context).primaryColor,
                            ),
                          for (final sec in secList)
                            _InfoChip(
                              icon: Icons.grid_view_rounded,
                              label: sec,
                              color: Colors.purple,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: Colors.grey[300]),
            ],
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _extractList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.whereType<Map<String, dynamic>>().toList();
    return [];
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  Color get _color {
    switch (role.toLowerCase()) {
      case 'admin':
        return Colors.red;
      case 'manager':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: _color,
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Add user sheet ─────────────────────────────────────────────────────────────

class _AddUserSheet extends StatefulWidget {
  final List<Map<String, dynamic>> roles;
  final List<Map<String, dynamic>> locations;
  final List<Map<String, dynamic>> sections;
  final Future<bool> Function(
    String invCode,
    int roleId,
    List<int> locationIds,
    List<int> sectionIds,
  )
  onSave;
  final String? Function() errorGetter;

  const _AddUserSheet({
    required this.roles,
    required this.locations,
    required this.sections,
    required this.onSave,
    required this.errorGetter,
  });

  @override
  State<_AddUserSheet> createState() => _AddUserSheetState();
}

class _AddUserSheetState extends State<_AddUserSheet> {
  final _invCodeCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  int? _selectedRoleId;
  final Set<int> _selectedLocationIds = {};
  final Set<int> _selectedSectionIds = {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _invCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRoleId == null) {
      setState(() => _error = 'Please select a role.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.onSave(
      _invCodeCtrl.text,
      _selectedRoleId!,
      _selectedLocationIds.toList(),
      _selectedSectionIds.toList(),
    );
    if (!ok && mounted) {
      setState(() {
        _saving = false;
        _error = widget.errorGetter() ?? 'Failed to add user.';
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
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SheetHandle(),
              const Text(
                'Add User',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter the invitation code from the user\'s account.',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
              ),
              const SizedBox(height: 20),

              if (_error != null) ...[
                _ErrorBox(message: _error!),
                const SizedBox(height: 16),
              ],

              // Invitation code
              TextFormField(
                controller: _invCodeCtrl,
                decoration: _inputDecoration(context, 'Invitation Code'),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Invitation code is required'
                    : null,
              ),
              const SizedBox(height: 16),

              // Role
              _SectionTitle('Role'),
              const SizedBox(height: 8),
              _RoleSelector(
                roles: widget.roles,
                selectedId: _selectedRoleId,
                onChanged: (id) => setState(() => _selectedRoleId = id),
              ),
              const SizedBox(height: 16),

              // Locations
              if (widget.locations.isNotEmpty) ...[
                _SectionTitle('Assign Locations'),
                const SizedBox(height: 8),
                _MultiCheckList(
                  items: widget.locations,
                  labelKey: 'location',
                  selectedIds: _selectedLocationIds,
                  onToggle: (id) => setState(() {
                    if (_selectedLocationIds.contains(id)) {
                      _selectedLocationIds.remove(id);
                    } else {
                      _selectedLocationIds.add(id);
                    }
                  }),
                ),
                const SizedBox(height: 16),
              ],

              // Sections
              if (widget.sections.isNotEmpty) ...[
                _SectionTitle('Assign Sections'),
                const SizedBox(height: 8),
                _MultiCheckList(
                  items: widget.sections,
                  labelKey: 'name',
                  selectedIds: _selectedSectionIds,
                  onToggle: (id) => setState(() {
                    if (_selectedSectionIds.contains(id)) {
                      _selectedSectionIds.remove(id);
                    } else {
                      _selectedSectionIds.add(id);
                    }
                  }),
                ),
                const SizedBox(height: 16),
              ],

              _SaveButton(saving: _saving, label: 'Add User', onTap: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Edit user sheet ────────────────────────────────────────────────────────────

class _EditUserSheet extends StatefulWidget {
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> roles;
  final List<Map<String, dynamic>> locations;
  final List<Map<String, dynamic>> sections;
  final Future<bool> Function(
    int? roleId,
    List<int> locationIds,
    List<int> sectionIds,
  )
  onSave;
  final VoidCallback onDelete;
  final String? Function() errorGetter;

  const _EditUserSheet({
    required this.user,
    required this.roles,
    required this.locations,
    required this.sections,
    required this.onSave,
    required this.onDelete,
    required this.errorGetter,
  });

  @override
  State<_EditUserSheet> createState() => _EditUserSheetState();
}

class _EditUserSheetState extends State<_EditUserSheet> {
  late int? _selectedRoleId;
  late Set<int> _selectedLocationIds;
  late Set<int> _selectedSectionIds;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();

    // Pre-populate from user data
    final userRoles = _extractList(widget.user['roles']);
    _selectedRoleId = userRoles.isNotEmpty
        ? int.tryParse(userRoles.first['id'].toString())
        : null;

    _selectedLocationIds = _extractList(widget.user['locations'])
        .map((l) => int.tryParse(l['id'].toString()) ?? 0)
        .where((id) => id != 0)
        .toSet();

    _selectedSectionIds = _extractList(widget.user['sections'])
        .map((s) => int.tryParse(s['id'].toString()) ?? 0)
        .where((id) => id != 0)
        .toSet();
  }

  List<Map<String, dynamic>> _extractList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.whereType<Map<String, dynamic>>().toList();
    return [];
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final ok = await widget.onSave(
      _selectedRoleId,
      _selectedLocationIds.toList(),
      _selectedSectionIds.toList(),
    );
    if (!ok && mounted) {
      setState(() {
        _saving = false;
        _error = widget.errorGetter() ?? 'Failed to update user.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name']?.toString() ?? '—';
    final email = widget.user['email']?.toString() ?? '';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetHandle(),
                  // User header
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: Theme.of(
                          context,
                        ).primaryColor.withValues(alpha: 0.12),
                        child: Text(
                          initials,
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (email.isNotEmpty)
                              Text(
                                email,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Delete button
                      IconButton(
                        icon: const Icon(
                          Icons.person_remove_outlined,
                          color: Colors.red,
                        ),
                        tooltip: 'Remove from establishment',
                        onPressed: widget.onDelete,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                children: [
                  if (_error != null) ...[
                    _ErrorBox(message: _error!),
                    const SizedBox(height: 16),
                  ],

                  // Role
                  _SectionTitle('Role'),
                  const SizedBox(height: 8),
                  _RoleSelector(
                    roles: widget.roles,
                    selectedId: _selectedRoleId,
                    onChanged: (id) => setState(() => _selectedRoleId = id),
                  ),
                  const SizedBox(height: 16),

                  // Locations
                  if (widget.locations.isNotEmpty) ...[
                    _SectionTitle('Locations'),
                    const SizedBox(height: 8),
                    _MultiCheckList(
                      items: widget.locations,
                      labelKey: 'location',
                      selectedIds: _selectedLocationIds,
                      onToggle: (id) => setState(() {
                        if (_selectedLocationIds.contains(id)) {
                          _selectedLocationIds.remove(id);
                        } else {
                          _selectedLocationIds.add(id);
                        }
                      }),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Sections
                  if (widget.sections.isNotEmpty) ...[
                    _SectionTitle('Sections'),
                    const SizedBox(height: 8),
                    _MultiCheckList(
                      items: widget.sections,
                      labelKey: 'name',
                      selectedIds: _selectedSectionIds,
                      onToggle: (id) => setState(() {
                        if (_selectedSectionIds.contains(id)) {
                          _selectedSectionIds.remove(id);
                        } else {
                          _selectedSectionIds.add(id);
                        }
                      }),
                    ),
                    const SizedBox(height: 16),
                  ],

                  _SaveButton(
                    saving: _saving,
                    label: 'Save Changes',
                    onTap: _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shared sub-widgets ─────────────────────────────────────────────────────────

class _SheetHandle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  final String message;
  const _ErrorBox({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 16, color: Colors.red.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: Colors.red.shade800, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  final List<Map<String, dynamic>> roles;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  const _RoleSelector({
    required this.roles,
    required this.selectedId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    if (roles.isEmpty) {
      return Text(
        'No roles available',
        style: TextStyle(color: Colors.grey[400], fontSize: 13),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: roles.map((r) {
        final id = int.tryParse(r['id'].toString());
        final label = r['role']?.toString() ?? r['name']?.toString() ?? '?';
        final isSelected = id == selectedId;
        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (_) => onChanged(id),
          selectedColor: Theme.of(context).primaryColor,
          labelStyle: TextStyle(
            color: isSelected
                ? Colors.white
                : Theme.of(context).textTheme.bodyMedium?.color,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          backgroundColor: Colors.grey.shade100,
          side: BorderSide(
            color: isSelected
                ? Theme.of(context).primaryColor
                : Colors.grey.shade300,
          ),
        );
      }).toList(),
    );
  }
}

class _MultiCheckList extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  final String labelKey;
  final Set<int> selectedIds;
  final ValueChanged<int> onToggle;

  const _MultiCheckList({
    required this.items,
    required this.labelKey,
    required this.selectedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade200),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final id = int.tryParse(item['id'].toString()) ?? 0;
          final label =
              item[labelKey]?.toString() ?? item['name']?.toString() ?? '—';
          final isChecked = selectedIds.contains(id);
          final isLast = i == items.length - 1;

          return Column(
            children: [
              InkWell(
                onTap: () => onToggle(id),
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(10) : Radius.zero,
                  bottom: isLast ? const Radius.circular(10) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      Checkbox(
                        value: isChecked,
                        onChanged: (_) => onToggle(id),
                        activeColor: Theme.of(context).primaryColor,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast) const Divider(height: 1, indent: 14, endIndent: 14),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final bool saving;
  final String label;
  final VoidCallback onTap;

  const _SaveButton({
    required this.saving,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: saving ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).primaryColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          elevation: 0,
        ),
        child: saving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}

InputDecoration _inputDecoration(BuildContext context, String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade300),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Theme.of(context).primaryColor, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}
