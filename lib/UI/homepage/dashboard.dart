import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:kitchen_track/UI/homepage/components/alerts_card.dart';
import 'package:kitchen_track/UI/homepage/components/analytic_cards.dart';
import 'package:kitchen_track/UI/homepage/components/analytic_info_card.dart';
import 'package:kitchen_track/UI/homepage/components/critical_stock_card.dart';
import 'package:kitchen_track/UI/homepage/components/custom_appbar.dart';
import 'package:kitchen_track/UI/homepage/components/drawer_menu.dart';
import 'package:kitchen_track/UI/homepage/components/quick_actions_row.dart';
import 'package:kitchen_track/UI/purchases/purchases_screen.dart';
import 'package:kitchen_track/UI/stock/request_stock_screen.dart';
import 'package:kitchen_track/UI/stock/transfers_screen.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/analytic_info_model.dart';
import 'package:kitchen_track/models/scan_result.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/dashboard_provider.dart';
import 'package:kitchen_track/providers/homepage/homepage_providers.dart';
import 'package:kitchen_track/providers/notification_provider.dart';
import 'package:kitchen_track/providers/settings_provider.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:provider/provider.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) => const _DashboardView();
}

class _DashboardView extends StatefulWidget {
  const _DashboardView();

  @override
  State<_DashboardView> createState() => _DashboardState();
}

class _DashboardState extends State<_DashboardView> {
  ScanResult? _lastShownResult;
  String? _trackedSectionId;
  String? _trackedLocationId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() {
    final auth = context.read<AuthProvider>();
    context.read<NotificationProvider>().fetchNotifications(auth.contextHeaders);
    return context.read<DashboardProvider>().fetchAll(auth.contextHeaders);
  }

  /// Called every build — detects section/location changes and triggers a re-fetch.
  void _checkContextChange(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sectionId = auth.selectedSection?['id']?.toString();
    final locationId = auth.selectedLocation?['id']?.toString();

    final changed =
        (_trackedSectionId != null && _trackedSectionId != sectionId) ||
        (_trackedLocationId != null && _trackedLocationId != locationId);

    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
    _trackedSectionId = sectionId;
    _trackedLocationId = locationId;
  }

  @override
  Widget build(BuildContext context) {
    _checkContextChange(context);
    final dashboard = context.watch<DashboardProvider>();
    final settings  = context.watch<SettingsProvider>();

    final visibleLowStock =
        settings.lowStockAlerts ? dashboard.lowStockCount : null;
    final visibleExpired =
        settings.expiryAlerts ? dashboard.expiredCount : null;

    return Consumer<ScanController>(
      builder: (context, scan, _) {
        if (scan.scanResult != null && scan.scanResult != _lastShownResult) {
          _lastShownResult = scan.scanResult;
        }

        return Scaffold(
          drawer: const DrawerMenu(),
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(appPadding),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CustomAppbar(),
                      const Gap(16),

                      // ── Critical banner ─────────────────────────────────
                      CriticalStockCard(
                        count: visibleLowStock,
                        onTap: () =>
                            context.read<HomepageProviders>().navigateTo(1),
                      ),
                      if (visibleLowStock == null || visibleLowStock > 0)
                        const Gap(16),

                      // ── KPI grid ─────────────────────────────────────────
                      AnalyticCards(
                        item: [
                          AnalyticInfoCard(
                            onPressed: () =>
                                context.read<HomepageProviders>().navigateTo(1),
                            info: AnalyticInfo(
                              title: 'Total Products',
                              count: dashboard.totalProducts,
                              svgSrc: 'assets/icons/box.svg',
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                          AnalyticInfoCard(
                            onPressed: () =>
                                context.read<HomepageProviders>().navigateTo(1),
                            info: AnalyticInfo(
                              title: 'Low Stock',
                              count: dashboard.lowStockCount,
                              svgSrc: 'assets/icons/box.svg',
                              color: orange,
                            ),
                          ),
                          AnalyticInfoCard(
                            onPressed: () =>
                                context.read<HomepageProviders>().navigateTo(1),
                            info: AnalyticInfo(
                              title: 'Expired Items',
                              count: dashboard.expiredCount,
                              svgSrc: 'assets/icons/calendar.svg',
                              color: red,
                            ),
                          ),
                          AnalyticInfoCard(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PurchasesScreen(),
                              ),
                            ),
                            info: AnalyticInfo(
                              title: 'Pending Orders',
                              count: dashboard.pendingOrdersCount,
                              svgSrc: 'assets/icons/order.svg',
                              color: purple,
                            ),
                          ),
                        ],
                      ),

                      const Gap(24),

                      // ── Quick actions ─────────────────────────────────────
                      Text(
                        'Quick Actions',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const Gap(12),
                      buildQuickActions(
                        onReceive: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const PurchasesScreen(),
                          ),
                        ),
                        onRequest: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RequestStockScreen(),
                          ),
                        ),
                        onTransfer: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const TransfersScreen(),
                          ),
                        ),
                      ),

                      const Gap(24),

                      // ── Alerts ───────────────────────────────────────────
                      AlertsCard(
                        lowStockCount: visibleLowStock,
                        expiredCount: visibleExpired,
                        onLowStockTap: () =>
                            context.read<HomepageProviders>().navigateTo(1),
                        onExpiredTap: () =>
                            context.read<HomepageProviders>().navigateTo(1),
                      ),

                      // ── Error banner ─────────────────────────────────────
                      if (dashboard.error != null) ...[
                        const Gap(12),
                        _ErrorBanner(onRetry: _refresh),
                      ],

                      const Gap(16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade400, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Could not load some data.',
              style: TextStyle(color: Colors.red.shade700, fontSize: 13),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 0),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Retry', style: TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
