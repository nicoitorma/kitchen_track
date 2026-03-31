import 'package:flutter/material.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:provider/provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AuthProvider>().fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: const _ProfileBody(),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return ListView(
      children: [
        // ── Header banner ────────────────────────────────────────────────
        _ProfileHeader(auth: auth),

        const SizedBox(height: 16),

        // ── Account Info ─────────────────────────────────────────────────
        _SectionCard(
          title: 'Account Info',
          children: [
            _EditFieldTile(
              icon: Icons.person_outline_rounded,
              label: 'Name',
              currentValue: auth.userName,
              keyboardType: TextInputType.name,
              onSave: (v) =>
                  context.read<AuthProvider>().updateProfile(name: v),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: Icons.email_outlined,
              label: 'Email',
              value: auth.userEmail.isNotEmpty ? auth.userEmail : '—',
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── Assignment ───────────────────────────────────────────────────
        _SectionCard(
          title: 'Assignment',
          children: [
            _InfoTile(
              icon: Icons.store_rounded,
              label: 'Establishment',
              value: auth.establishmentName.isNotEmpty
                  ? auth.establishmentName
                  : '—',
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: Icons.grid_view_rounded,
              label: 'Section',
              value: auth.sectionName.isNotEmpty ? auth.sectionName : 'Not set',
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: auth.locationName.isNotEmpty
                  ? auth.locationName
                  : 'All locations',
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── Security ─────────────────────────────────────────────────────
        _SectionCard(
          title: 'Security',
          children: [
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              title: const Text(
                'Change Password',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              trailing: const Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey,
              ),
              onTap: () => _showChangePasswordSheet(context),
            ),
          ],
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  void _showChangePasswordSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ChangePasswordSheet(
        onSubmit: (current, newPwd, confirm) =>
            context.read<AuthProvider>().changePassword(
              currentPassword: current,
              newPassword: newPwd,
              confirmPassword: confirm,
            ),
      ),
    );
  }
}

// ── Profile header ─────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final AuthProvider auth;
  const _ProfileHeader({required this.auth});

  @override
  Widget build(BuildContext context) {
    final initials = auth.userName.isNotEmpty
        ? auth.userName[0].toUpperCase()
        : 'U';

    return Container(
      color: Theme.of(context).primaryColor,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      child: Column(
        children: [
          // Avatar
          CircleAvatar(
            radius: 38,
            backgroundColor: Colors.white.withValues(alpha: 0.2),
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            auth.userName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (auth.userEmail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              auth.userEmail,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
              ),
            ),
          ],
          if (auth.userRoles.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: auth.userRoles
                  .map(
                    (role) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        role,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Section card ────────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.grey[500],
                letterSpacing: 1.1,
              ),
            ),
          ),
          Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            elevation: 0.5,
            shadowColor: Colors.black12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Column(children: children),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Info tile (read-only) ───────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: Theme.of(context).primaryColor.withValues(alpha: 0.7),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Editable field tile ────────────────────────────────────────────────────────

class _EditFieldTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final String currentValue;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;

  /// Called with the trimmed new value. Returns null on success, error on failure.
  final Future<String?> Function(String) onSave;

  const _EditFieldTile({
    required this.icon,
    required this.label,
    required this.currentValue,
    required this.onSave,
    this.keyboardType = TextInputType.text,
    this.validator,
  });

  @override
  State<_EditFieldTile> createState() => _EditFieldTileState();
}

class _EditFieldTileState extends State<_EditFieldTile> {
  bool _editing = false;
  late final TextEditingController _ctrl;
  final _formKey = GlobalKey<FormState>();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.currentValue);
  }

  @override
  void didUpdateWidget(_EditFieldTile old) {
    super.didUpdateWidget(old);
    // Sync value when provider notifies (e.g. after fetchProfile)
    if (!_editing && old.currentValue != widget.currentValue) {
      _ctrl.text = widget.currentValue;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? true)) return;
    final value = _ctrl.text.trim();
    if (value == widget.currentValue) {
      setState(() => _editing = false);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.onSave(value);

    if (!mounted) return;
    if (error == null) {
      setState(() {
        _saving = false;
        _editing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.label} updated successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  void _cancel() {
    _ctrl.text = widget.currentValue;
    setState(() {
      _editing = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  widget.icon,
                  size: 20,
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _editing
                      ? TextFormField(
                          controller: _ctrl,
                          autofocus: true,
                          keyboardType: widget.keyboardType,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _saving ? null : _save(),
                          validator:
                              widget.validator ??
                              (v) => (v == null || v.trim().isEmpty)
                                  ? '${widget.label} cannot be empty'
                                  : null,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: Theme.of(context).primaryColor,
                                width: 1.5,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: Colors.red.shade300,
                              ),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: Colors.red.shade400,
                                width: 1.5,
                              ),
                            ),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.label,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[500],
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.currentValue.isNotEmpty
                                  ? widget.currentValue
                                  : '—',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
                if (_editing) ...[
                  const SizedBox(width: 8),
                  _saving
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).primaryColor,
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                color: Colors.grey,
                              ),
                              iconSize: 20,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _cancel,
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              icon: Icon(
                                Icons.check_rounded,
                                color: Theme.of(context).primaryColor,
                              ),
                              iconSize: 20,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: _save,
                            ),
                          ],
                        ),
                ] else
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Colors.grey,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => setState(() {
                      _editing = true;
                      _error = null;
                    }),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 34),
                child: Text(
                  _error!,
                  style: TextStyle(fontSize: 12, color: Colors.red.shade600),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Change password sheet ──────────────────────────────────────────────────────

class _ChangePasswordSheet extends StatefulWidget {
  final Future<String?> Function(String current, String newPwd, String confirm)
  onSubmit;

  const _ChangePasswordSheet({required this.onSubmit});

  @override
  State<_ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<_ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _saving = false;
  String? _error;
  bool _success = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.onSubmit(
      _currentCtrl.text,
      _newCtrl.text,
      _confirmCtrl.text,
    );

    if (!mounted) return;
    if (error == null) {
      setState(() {
        _saving = false;
        _success = true;
      });
    } else {
      setState(() {
        _saving = false;
        _error = error;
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
      padding: EdgeInsets.fromLTRB(24, 16, 24, 24 + bottomInset),
      child: _success ? _SuccessView() : _FormView(this),
    );
  }
}

class _SuccessView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Handle(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.lock_open_outlined,
            size: 40,
            color: Colors.green.shade600,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Password Changed',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Your password has been updated successfully.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: Colors.grey[500], height: 1.4),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Done',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _FormView extends StatelessWidget {
  final _ChangePasswordSheetState s;
  const _FormView(this.s);

  @override
  Widget build(BuildContext context) {
    return Form(
      key: s._formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Handle(),
          const Text(
            'Change Password',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 20),

          if (s._error != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                      s._error!,
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          _PwdField(
            controller: s._currentCtrl,
            label: 'Current Password',
            obscure: s._obscureCurrent,
            onToggle: () =>
                s.setState(() => s._obscureCurrent = !s._obscureCurrent),
            validator: (v) => (v == null || v.isEmpty)
                ? 'Current password is required'
                : null,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          _PwdField(
            controller: s._newCtrl,
            label: 'New Password',
            obscure: s._obscureNew,
            onToggle: () => s.setState(() => s._obscureNew = !s._obscureNew),
            validator: (v) {
              if (v == null || v.isEmpty) return 'New password is required';
              if (v.length < 8) return 'At least 8 characters';
              return null;
            },
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          _PwdField(
            controller: s._confirmCtrl,
            label: 'Confirm New Password',
            obscure: s._obscureConfirm,
            onToggle: () =>
                s.setState(() => s._obscureConfirm = !s._obscureConfirm),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Please confirm your password';
              if (v != s._newCtrl.text) return 'Passwords do not match';
              return null;
            },
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => s._saving ? null : s._submit(),
          ),
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: s._saving ? null : s._submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Theme.of(
                  context,
                ).primaryColor.withValues(alpha: 0.6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: s._saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : const Text(
                      'Update Password',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PwdField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool obscure;
  final VoidCallback onToggle;
  final String? Function(String?) validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;

  const _PwdField({
    required this.controller,
    required this.label,
    required this.obscure,
    required this.onToggle,
    required this.validator,
    required this.textInputAction,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      textInputAction: textInputAction,
      onFieldSubmitted: onSubmitted,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline, size: 20),
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 20,
          ),
          onPressed: onToggle,
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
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
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.red.shade300),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
