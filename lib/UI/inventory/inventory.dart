import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/homepage/components/custom_appbar.dart';
import 'package:kitchen_track/UI/homepage/components/drawer_menu.dart';
import 'package:kitchen_track/UI/inventory/components/product_card.dart';
import 'package:kitchen_track/UI/inventory/components/search_field.dart';
import 'package:kitchen_track/UI/inventory/product_detail_screen.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/providers/auth_provider.dart';
import 'package:kitchen_track/providers/homepage/homepage_providers.dart';
import 'package:kitchen_track/providers/inventory/inventory_provider.dart';
import 'package:provider/provider.dart';

class Inventory extends StatefulWidget {
  const Inventory({super.key});

  @override
  State<Inventory> createState() => _InventoryState();
}

class _InventoryState extends State<Inventory> {
  final ScrollController _scroll = ScrollController();
  Timer? _debounce;
  String _trackedSectionId = '';
  String _trackedLocationId = '';
  String _currentSearch = '';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  // Detect section changes here — never mutate state inside build()
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    final sectionId  = auth.selectedSection?['id']?.toString()  ?? '';
    final locationId = auth.selectedLocation?['id']?.toString() ?? '';

    if (sectionId != _trackedSectionId || locationId != _trackedLocationId) {
      _trackedSectionId  = sectionId;
      _trackedLocationId = locationId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(search: _currentSearch);
      });
    }
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _load({String search = ''}) {
    if (!mounted) return;
    _currentSearch = search;
    final auth = context.read<AuthProvider>();
    context
        .read<InventoryProvider>()
        .fetchProducts(auth.contextHeaders, search: search);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () {
        if (mounted) _load(search: value);
      },
    );
  }

  void _onScroll() {
    if (!mounted) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      context.read<InventoryProvider>().loadMore();
    }
  }

  Future<void> _onRefresh() async {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    await context
        .read<InventoryProvider>()
        .fetchProducts(auth.contextHeaders, search: _currentSearch);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AuthProvider>(); // register dependency so didChangeDependencies fires on location/section change
    final inv = context.watch<InventoryProvider>();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          context.read<HomepageProviders>().navigateTo(0);
        }
      },
      child: Scaffold(
        drawer: const DrawerMenu(),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(appPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CustomAppbar(),
                const SizedBox(height: 10),

                // Header row
                Row(
                  children: [
                    const Text(
                      'Inventory',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    if (inv.products.isNotEmpty)
                      Text(
                        '${inv.products.length} items',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                SearchField(onChanged: _onSearchChanged),
                const SizedBox(height: 10),

                Expanded(child: _buildList(inv)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(InventoryProvider inv) {
    if (inv.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (inv.error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
            const SizedBox(height: 8),
            Text(
              inv.error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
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

    if (inv.products.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 12),
            Text(
              'No products found',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: inv.products.length + (inv.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == inv.products.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final product = inv.products[index];
          return ProductCard(
            product: product,
            onTap: () async {
              final updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => ProductDetailScreen(product: product),
                ),
              );
              if (updated == true && mounted) _load(search: _currentSearch);
            },
            onDelete: () async {
              final messenger = ScaffoldMessenger.of(context);
              final success = await context
                  .read<InventoryProvider>()
                  .deleteProduct(product.id);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    success
                        ? '${product.name} deleted.'
                        : 'Failed to delete ${product.name}.',
                  ),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
          );
        },
      ),
    );
  }
}
