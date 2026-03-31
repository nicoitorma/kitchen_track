import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/settings_provider.dart';
import 'package:provider/provider.dart';

class AppSettingsScreen extends StatelessWidget {
  const AppSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Settings'),
      ),
      body: const _SettingsBody(),
    );
  }
}

// ── Body ───────────────────────────────────────────────────────────────────────

class _SettingsBody extends StatelessWidget {
  const _SettingsBody();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return ListView(
      children: [
        // ── Appearance ────────────────────────────────────────────────────
        _SectionHeader('Appearance'),
        _SettingsCard(
          children: [
            _ToggleTile(
              icon: Icons.dark_mode_rounded,
              iconColor: Colors.indigo,
              title: 'Dark Mode',
              subtitle: 'Switch to a darker interface',
              value: settings.isDarkMode,
              onChanged: settings.setDarkMode,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _ColorThemeTile(
              selectedIndex: settings.themeIndex,
              onSelected: settings.setThemeIndex,
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── Alerts & Warnings ─────────────────────────────────────────────
        _SectionHeader('Alerts & Warnings'),
        _SettingsCard(
          children: [
            _ToggleTile(
              icon: Icons.warning_amber_rounded,
              iconColor: orange,
              title: 'Low Stock Alerts',
              subtitle: 'Show warnings for items running low',
              value: settings.lowStockAlerts,
              onChanged: settings.setLowStockAlerts,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _ToggleTile(
              icon: Icons.cancel_outlined,
              iconColor: red,
              title: 'Expiry Alerts',
              subtitle: 'Show warnings for expired products',
              value: settings.expiryAlerts,
              onChanged: settings.setExpiryAlerts,
            ),
          ],
        ),

        const SizedBox(height: 12),

        // ── About ─────────────────────────────────────────────────────────
        _SectionHeader('About'),
        _SettingsCard(
          children: [
            _InfoTile(
              icon: Icons.apps_rounded,
              label: 'App Name',
              value: AppConfig.appName,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _InfoTile(
              icon: Icons.info_outline_rounded,
              label: 'Version',
              value: AppConfig.appVersion,
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            _CopyTile(
              icon: Icons.dns_outlined,
              label: 'Server',
              value: AppConfig.apiBase,
            ),
          ],
        ),

        const SizedBox(height: 24),
      ],
    );
  }
}

// ── Section header ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        title.toUpperCase(),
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

// ── Settings card ──────────────────────────────────────────────────────────────

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        elevation: 0.5,
        shadowColor: Colors.black12,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(children: children),
        ),
      ),
    );
  }
}

// ── Color theme tile ───────────────────────────────────────────────────────────

class _ColorThemeTile extends StatelessWidget {
  final int selectedIndex;
  final void Function(int) onSelected;

  const _ColorThemeTile({
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final presets = SettingsProvider.themePresets;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.palette_outlined,
                    size: 18, color: Colors.purple),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme Color',
                      style: TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Choose an accent color for the app',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Color swatches
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(presets.length, (i) {
              final preset = presets[i];
              final isSelected = i == selectedIndex;
              return Tooltip(
                message: preset.name,
                child: GestureDetector(
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: preset.color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(
                              color: isDark ? Colors.white : Colors.black26,
                              width: 3,
                            )
                          : Border.all(color: Colors.transparent, width: 3),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: preset.color.withValues(alpha: 0.5),
                                blurRadius: 8,
                                spreadRadius: 1,
                              )
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check_rounded,
                            color: Colors.white, size: 20)
                        : null,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 4),
          // Color name label
          Center(
            child: Text(
              presets[selectedIndex].name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: presets[selectedIndex].color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Toggle tile ────────────────────────────────────────────────────────────────

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Info tile (read-only) ──────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: primary.withValues(alpha: 0.7)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                const SizedBox(height: 2),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Copy tile (tap to copy value to clipboard) ─────────────────────────────────

class _CopyTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final String value;

  const _CopyTile(
      {required this.icon, required this.label, required this.value});

  @override
  State<_CopyTile> createState() => _CopyTileState();
}

class _CopyTileState extends State<_CopyTile> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: _copy,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(widget.icon,
                size: 20, color: primary.withValues(alpha: 0.7)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.label,
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey[500])),
                  const SizedBox(height: 2),
                  Text(
                    widget.value,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.grey[400] : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _copied
                  ? const Icon(Icons.check_rounded,
                      key: ValueKey('check'), color: Colors.green, size: 18)
                  : Icon(Icons.copy_outlined,
                      key: const ValueKey('copy'),
                      color: Colors.grey[400],
                      size: 18),
            ),
          ],
        ),
      ),
    );
  }
}
