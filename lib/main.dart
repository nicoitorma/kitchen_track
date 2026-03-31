import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/auth/login.dart';
import 'package:kitchen_track/services/local_notification_service.dart';
import 'package:kitchen_track/UI/auth/select_establishment.dart';
import 'package:kitchen_track/UI/auth/select_section.dart';
import 'package:kitchen_track/UI/auth/signup.dart';
import 'package:kitchen_track/UI/homepage/components/quick_scan_screen.dart';
import 'package:kitchen_track/UI/homepage/components/scan_item.dart';
import 'package:kitchen_track/UI/homepage/dashboard.dart';
import 'package:kitchen_track/UI/inventory/create_product.dart';
import 'package:kitchen_track/UI/inventory/inventory.dart';
import 'package:kitchen_track/UI/purchases/purchases_screen.dart';
import 'package:kitchen_track/UI/stock/stock_hub_screen.dart';
import 'package:kitchen_track/providers/dashboard_provider.dart';
import 'package:kitchen_track/providers/homepage/homepage_providers.dart';
import 'package:kitchen_track/providers/inventory/create_product_provider.dart';
import 'package:kitchen_track/providers/inventory/inventory_provider.dart';
import 'package:kitchen_track/providers/inventory/filtered_products_provider.dart';
import 'package:kitchen_track/providers/inventory/quick_scan_provider.dart';
import 'package:kitchen_track/providers/print_qr_provider.dart';
import 'package:kitchen_track/providers/purchase_provider.dart';
import 'package:kitchen_track/providers/stock_provider.dart';
import 'package:kitchen_track/providers/notification_provider.dart';
import 'package:kitchen_track/providers/reports_provider.dart';
import 'package:kitchen_track/providers/settings_provider.dart';
import 'package:kitchen_track/providers/user_management_provider.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalNotificationService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => HomepageProviders()),
        ChangeNotifierProvider(create: (_) => ScanController()),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => CreateProductProvider()),
        ChangeNotifierProvider(create: (_) => QuickScanProvider()),
        ChangeNotifierProvider(create: (_) => FilteredProductsProvider()),
        ChangeNotifierProvider(create: (_) => PrintQrProvider()),
        ChangeNotifierProvider(create: (_) => PurchaseProvider()),
        ChangeNotifierProvider(create: (_) => StockProvider()),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => UserManagementProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: Consumer<SettingsProvider>(
        builder: (_, settings, __) => MaterialApp(
          title: 'Pantry Atlas',
          debugShowCheckedModeBanner: false,
          theme: settings.lightTheme,
          darkTheme: settings.darkTheme,
          themeMode: settings.themeMode,
          // The Root of the app is now the AuthWrapper
          home: const AuthWrapper(),
          routes: {'/register': (context) => const RegisterScreen()},
        ),
      ),
    );
  }
}

/// Routes the user based on auth status and session step
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (auth.status == AuthStatus.unauthenticated) {
      return const LoginScreen();
    }

    // Authenticated — route by session step
    switch (auth.sessionStep) {
      case SessionStep.selectEstablishment:
        return const SelectEstablishmentScreen();
      case SessionStep.selectSection:
        return const SelectSectionScreen();
      case SessionStep.ready:
        return const MainNavigation();
    }
  }
}

/// This was your original Scaffold, moved to its own widget
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const QuickScanScreen()),
    );
  }

  void _openCreateProduct({String? barcode}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CreateProductScreen(initialBarcode: barcode),
      ),
    );
  }

  void _showAddProductSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetCtx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Add Product',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.qr_code_scanner_rounded,
                color: Theme.of(context).primaryColor,
              ),
            ),
            title: const Text('Scan Barcode / QR Code'),
            subtitle: const Text('Pre-fill details from scan'),
            onTap: () async {
              Navigator.pop(sheetCtx);
              context.read<ScanController>().clear();
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ScanItem()),
              );
              if (!mounted) return;
              final barcode = context.read<ScanController>().barcode?.rawValue;
              _openCreateProduct(barcode: barcode);
            },
          ),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.edit_outlined, color: Colors.grey),
            ),
            title: const Text('Fill Manually'),
            subtitle: const Text('Enter product details by hand'),
            onTap: () {
              Navigator.pop(sheetCtx);
              _openCreateProduct();
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTab = context.watch<HomepageProviders>().currentTab;

    final List<Widget> pages = [
      const Dashboard(),
      const Inventory(),
      const PurchasesScreen(),
      const StockHubScreen(),
    ];

    return PopScope(
      // On non-Dashboard tabs, back goes to Dashboard instead of exiting
      canPop: currentTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<HomepageProviders>().navigateTo(0);
        }
      },
      child: Scaffold(
        body: pages[currentTab],
        floatingActionButton: FloatingActionButton(
          onPressed: currentTab == 1 ? _showAddProductSheet : _openScanner,
          elevation: 4,
          child: Icon(
            currentTab == 1 ? Icons.add_rounded : Icons.qr_code_scanner_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          elevation: 8,
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  selected: currentTab == 0,
                  onTap: () => context.read<HomepageProviders>().navigateTo(0),
                ),
                _NavItem(
                  icon: Icons.inventory_2_rounded,
                  label: 'Inventory',
                  selected: currentTab == 1,
                  onTap: () => context.read<HomepageProviders>().navigateTo(1),
                ),
                const SizedBox(width: 56),
                _NavItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'Purchases',
                  selected: currentTab == 2,
                  onTap: () => context.read<HomepageProviders>().navigateTo(2),
                ),
                _NavItem(
                  icon: Icons.inventory_outlined,
                  label: 'Stock',
                  selected: currentTab == 3,
                  onTap: () => context.read<HomepageProviders>().navigateTo(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? Theme.of(context).primaryColor : Colors.grey;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
