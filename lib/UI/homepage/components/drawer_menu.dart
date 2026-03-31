import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/inventory/create_product.dart';
import 'package:kitchen_track/UI/inventory/filtered_products_screen.dart';
import 'package:kitchen_track/UI/manage/manage_list_screen.dart';
import 'package:kitchen_track/UI/print_qr/print_qr_screen.dart';
import 'package:kitchen_track/UI/purchases/purchases_screen.dart';
import 'package:kitchen_track/UI/purchases/purchase_order_screen.dart';
import 'package:kitchen_track/UI/stock/receive_stock_screen.dart';
import 'package:kitchen_track/UI/stock/request_stock_screen.dart';
import 'package:kitchen_track/UI/stock/transfers_screen.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/UI/reports/reports_screen.dart';
import 'package:kitchen_track/UI/manage/user_management_screen.dart';
import 'package:kitchen_track/UI/manage/roles_screen.dart';
import 'package:kitchen_track/providers/roles_provider.dart';
import 'package:kitchen_track/UI/profile/profile_screen.dart';
import 'package:kitchen_track/UI/settings/app_settings_screen.dart';
import 'package:kitchen_track/providers/homepage/homepage_providers.dart';
import 'package:kitchen_track/providers/inventory/filtered_products_provider.dart';
import 'package:kitchen_track/providers/manage_provider.dart';
import 'package:kitchen_track/providers/print_qr_provider.dart';
import 'package:kitchen_track/UI/help/help_screen.dart';
import 'package:provider/provider.dart';

class DrawerMenu extends StatelessWidget {
  const DrawerMenu({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Drawer(
      backgroundColor: Theme.of(context).cardColor,
      child: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────────────
            const _DrawerHeader(),

            // ── Context pickers ─────────────────────────────────────────────
            const _ContextPicker(),

            const Divider(height: 1),

            // ── Scrollable nav ──────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  // INVENTORY
                  _SectionLabel('INVENTORY'),
                  _DrawerItem(
                    icon: Icons.inventory_2_outlined,
                    label: 'Product List',
                    onTap: () => _go(context, 1),
                  ),
                  _DrawerItem(
                    icon: Icons.add_box_outlined,
                    label: 'Create Product',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CreateProductScreen(),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.cancel_outlined,
                    label: 'Expired Products',
                    color: red,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: context.read<FilteredProductsProvider>(),
                            child: const FilteredProductsScreen(
                              filter: ProductFilter.expired,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.warning_amber_rounded,
                    label: 'Low Stocks',
                    color: orange,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: context.read<FilteredProductsProvider>(),
                            child: const FilteredProductsScreen(
                              filter: ProductFilter.lowStock,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Print QR Code',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChangeNotifierProvider.value(
                            value: context.read<PrintQrProvider>(),
                            child: const PrintQrScreen(),
                          ),
                        ),
                      );
                    },
                  ),

                  const Divider(indent: 16, endIndent: 16, height: 20),
                  _SectionLabel('MANAGE'),
                  _DrawerItem(
                    icon: Icons.category_outlined,
                    label: 'Categories',
                    onTap: () => _openManage(context, categoriesConfig),
                  ),
                  _DrawerItem(
                    icon: Icons.location_on_outlined,
                    label: 'Locations',
                    onTap: () => _openManage(context, locationsConfig),
                  ),
                  _DrawerItem(
                    icon: Icons.shelves,
                    label: 'Storage',
                    onTap: () => _openManage(context, storagesConfig),
                  ),
                  _DrawerItem(
                    icon: Icons.straighten_rounded,
                    label: 'Units',
                    onTap: () => _openManage(context, unitsConfig),
                  ),

                  const Divider(indent: 16, endIndent: 16, height: 20),

                  // STOCK
                  _SectionLabel('STOCK'),
                  _DrawerItem(
                    icon: Icons.swap_horiz_rounded,
                    label: 'Request Stock',
                    onTap: () =>
                        _openStock(context, const RequestStockScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.local_shipping_outlined,
                    label: 'Stock Transfer',
                    onTap: () => _openStock(context, const TransfersScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.move_to_inbox_rounded,
                    label: 'Receive Stock',
                    onTap: () =>
                        _openStock(context, const ReceiveStockScreen()),
                  ),

                  // PURCHASES
                  const Divider(indent: 16, endIndent: 16, height: 20),
                  _SectionLabel('PURCHASES'),
                  _DrawerItem(
                    icon: Icons.business_outlined,
                    label: 'Suppliers',
                    onTap: () => _openManage(context, suppliersConfig),
                  ),
                  _DrawerItem(
                    icon: Icons.receipt_long_outlined,
                    label: 'Purchases',
                    onTap: () => _openPurchases(context),
                  ),
                  _DrawerItem(
                    icon: Icons.add_shopping_cart_rounded,
                    label: 'Purchase Order',
                    onTap: () => _openPurchaseOrder(context),
                  ),

                  // ADMIN — visible only to Admin/Manager
                  if (auth.isAdmin || auth.isManager) ...[
                    const Divider(indent: 16, endIndent: 16, height: 20),
                    _SectionLabel('ADMIN'),
                    _DrawerItem(
                      icon: Icons.bar_chart_rounded,
                      label: 'Reports & Analytics',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReportsScreen(),
                          ),
                        );
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.people_outline_rounded,
                      label: 'User Management',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const UserManagementScreen(),
                          ),
                        );
                      },
                    ),
                    if (auth.isAdmin)
                      _DrawerItem(
                        icon: Icons.shield_outlined,
                        label: 'Roles & Permissions',
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChangeNotifierProvider(
                                create: (_) => RolesProvider(),
                                child: const RolesScreen(),
                              ),
                            ),
                          );
                        },
                      ),
                  ],

                  const Divider(indent: 16, endIndent: 16, height: 20),

                  // GENERAL
                  _DrawerItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Profile',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'App Settings',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AppSettingsScreen(),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.help_outline_rounded,
                    label: 'Help & Support',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HelpScreen(),
                        ),
                      );
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.logout_rounded,
                    label: 'Logout',
                    color: Colors.red,
                    onTap: () => _confirmLogout(context, auth),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _go(BuildContext context, int tab) {
    Navigator.pop(context);
    context.read<HomepageProviders>().navigateTo(tab);
  }

  void _openStock(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openPurchases(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PurchasesScreen()),
    );
  }

  void _openPurchaseOrder(BuildContext context) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const PurchaseOrderScreen()),
    );
  }

  void _openManage(BuildContext context, ManageConfig config) {
    Navigator.pop(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider(
          create: (_) => ManageProvider(),
          child: ManageListScreen(config: config),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, AuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // close dialog
              Navigator.pop(context); // close drawer
              auth.logout();
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(0),
          bottomRight: Radius.circular(0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.25),
            child: Text(
              auth.userName.isNotEmpty ? auth.userName[0].toUpperCase() : 'U',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Name
          Text(
            auth.userName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          // Email
          if (auth.userEmail.isNotEmpty)
            Text(
              auth.userEmail,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 12,
              ),
            ),
          const SizedBox(height: 6),
          // Role chips
          if (auth.userRoles.isNotEmpty)
            Wrap(
              spacing: 6,
              children: auth.userRoles
                  .map(
                    (role) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        role,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 4),
          // Establishment
          Row(
            children: [
              const Icon(Icons.store_rounded, size: 13, color: Colors.white70),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  auth.establishmentName,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Context pickers ───────────────────────────────────────────────────────────

class _ContextPicker extends StatelessWidget {
  const _ContextPicker();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          _PickerRow(
            icon: Icons.grid_view_rounded,
            label: 'Section',
            value: auth.sectionName.isEmpty ? 'Not selected' : auth.sectionName,
            onTap: () => _showSectionPicker(context),
          ),
          const SizedBox(height: 6),
          _PickerRow(
            icon: Icons.location_on_outlined,
            label: 'Location',
            value: auth.locationName.isEmpty
                ? 'All locations'
                : auth.locationName,
            onTap: () => _showLocationPicker(context),
          ),
        ],
      ),
    );
  }

  void _showSectionPicker(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final estId = auth.selectedEstablishment?['id'];
    if (estId == null) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _PickerSheet(
        title: 'Select Section',
        future: auth.fetchSections(int.parse(estId.toString())),
        currentId: auth.selectedSection?['id'],
        onSelect: (item) {
          auth.selectSection(item);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _showLocationPicker(BuildContext context) {
    final auth = context.read<AuthProvider>();
    final estId = auth.selectedEstablishment?['id'];
    if (estId == null) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _PickerSheet(
        title: 'Select Location',
        future: auth.fetchLocations(int.parse(estId.toString())),
        currentId: auth.selectedLocation?['id'],
        allowClear: true,
        onSelect: (item) {
          auth.selectLocation(item);
          Navigator.pop(context);
        },
        onClear: () {
          auth.selectLocation(null);
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Icon(icon, size: 16, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8),
              Text(
                '$label: ',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(
                Icons.unfold_more_rounded,
                size: 16,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerSheet extends StatelessWidget {
  final String title;
  final Future<List<Map<String, dynamic>>> future;
  final dynamic currentId;
  final bool allowClear;
  final void Function(Map<String, dynamic>) onSelect;
  final VoidCallback? onClear;

  const _PickerSheet({
    required this.title,
    required this.future,
    required this.onSelect,
    this.currentId,
    this.allowClear = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              if (allowClear && onClear != null)
                TextButton(onPressed: onClear, child: const Text('Clear')),
            ],
          ),
        ),
        const Divider(height: 1),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              );
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              );
            }
            if ((snapshot.data ?? []).isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No items found.',
                  style: TextStyle(color: Colors.grey),
                ),
              );
            }
            final items = snapshot.data!;
            return ListView.builder(
              shrinkWrap: true,
              itemCount: items.length,
              itemBuilder: (_, i) {
                final item = items[i];
                final name =
                    (item['name'] ??
                            item['location'] ??
                            item['location_name'] ??
                            '')
                        .toString();
                final isSelected =
                    currentId != null &&
                    item['id'].toString() == currentId.toString();
                return ListTile(
                  title: Text(name),
                  trailing: isSelected
                      ? Icon(Icons.check_rounded,
                          color: Theme.of(context).primaryColor)
                      : null,
                  onTap: () => onSelect(item),
                );
              },
            );
          },
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.grey[400],
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).textTheme.bodyMedium?.color ?? Colors.black87;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: c),
      title: Text(label, style: TextStyle(fontSize: 14, color: c)),
      onTap: onTap,
      horizontalTitleGap: 8,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
    );
  }
}
