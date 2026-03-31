import 'package:flutter/material.dart';

// ── Data models ────────────────────────────────────────────────────────────────

class _HelpTopic {
  final String title;
  final List<String> steps;
  const _HelpTopic({required this.title, required this.steps});
}

class _HelpCategory {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final List<_HelpTopic> topics;
  const _HelpCategory({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.topics,
  });
}

// ── Help content ──────────────────────────────────────────────────────────────

const _categories = <_HelpCategory>[
  _HelpCategory(
    title: 'Getting Started',
    description: 'Login, setup, and navigation basics',
    icon: Icons.rocket_launch_outlined,
    color: Color(0xFF1E88E5),
    topics: [
      _HelpTopic(
        title: 'How to Log In',
        steps: [
          'Open the app — you will be taken to the Login screen.',
          'Enter your registered email address and password.',
          'Tap the "Login" button to proceed.',
          'On success, you will be taken to the Establishment selection screen.',
          'If you forgot your password, tap "Forgot Password" and follow the recovery link.',
        ],
      ),
      _HelpTopic(
        title: 'Selecting an Establishment',
        steps: [
          'After login, a list of establishments you belong to will appear.',
          'Tap the establishment you are currently working in.',
          'You will then be taken to the Section selection screen.',
          'You can always log out and pick a different establishment later.',
        ],
      ),
      _HelpTopic(
        title: 'Selecting a Section',
        steps: [
          'Choose the section you are working in from the list.',
          'If no sections exist and you are an Admin, tap the "+" FAB to create one.',
          'After selecting a section, you will land on the main Dashboard.',
          'You can change your active section anytime from the Drawer menu.',
        ],
      ),
      _HelpTopic(
        title: 'Changing Section or Location',
        steps: [
          'Open the side drawer by tapping the menu icon (☰) on the top-left.',
          'Below your profile info, you will see Section and Location picker rows.',
          'Tap "Section" to switch which section you are currently viewing.',
          'Tap "Location" to filter inventory data by a specific location.',
          'Tap "Clear" in the Location picker to view all locations at once.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Dashboard',
    description: 'Overview, KPI cards, quick actions, and alerts',
    icon: Icons.dashboard_outlined,
    color: Color(0xFF00897B),
    topics: [
      _HelpTopic(
        title: 'Understanding the Dashboard',
        steps: [
          'The Dashboard is the home screen shown after login.',
          'It gives you a real-time snapshot of your inventory health.',
          'Pull down anywhere on the screen to refresh all data.',
          'If data fails to load, a retry banner appears at the top — tap it to reload.',
          'The displayed data is filtered by your currently selected Section and Location.',
        ],
      ),
      _HelpTopic(
        title: 'KPI Summary Cards',
        steps: [
          'Four summary cards appear at the top of the Dashboard.',
          '"Total Products" — the total number of active products in your inventory.',
          '"Low Stock" — products currently below their minimum quantity threshold.',
          '"Expired Items" — products that have passed their expiry date.',
          '"Pending Orders" — open purchase orders awaiting fulfillment.',
          'Tapping a card navigates you to the relevant filtered product list.',
        ],
      ),
      _HelpTopic(
        title: 'Using Quick Actions',
        steps: [
          'Quick Actions are shortcut buttons for the most common daily operations.',
          'Tap "Receive" to quickly go to the Receive Stock screen.',
          'Tap "Request" to quickly go to the Request Stock screen.',
          'Tap "Transfer" to quickly go to the Stock Transfers screen.',
        ],
      ),
      _HelpTopic(
        title: 'Alerts & Critical Stock',
        steps: [
          'The Alerts card highlights items needing immediate attention.',
          'Red items are products that have expired.',
          'Orange items are products running below minimum stock levels.',
          'Tapping an alert item opens the product\'s detail screen.',
          'The Critical Stock section shows the most urgently low-stock products.',
          'Disable alert types in App Settings if you want to hide specific alerts.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Inventory Management',
    description: 'Products, search, QR codes, and stock filters',
    icon: Icons.inventory_2_outlined,
    color: Color(0xFF3949AB),
    topics: [
      _HelpTopic(
        title: 'Viewing the Product List',
        steps: [
          'Open the Drawer and tap "Product List" under the Inventory section.',
          'All products are shown in cards with name, quantity, category, and location.',
          'Scroll down to load more products — the list uses infinite scroll pagination.',
          'Pull down to refresh the entire list.',
          'The list automatically reflects your selected Section and Location context.',
        ],
      ),
      _HelpTopic(
        title: 'Searching for a Product',
        steps: [
          'Tap the search bar at the top of the Product List screen.',
          'Type any part of the product name you are looking for.',
          'Search results update automatically after a short pause.',
          'Clear the search field to return to the full product list.',
        ],
      ),
      _HelpTopic(
        title: 'Viewing Product Details',
        steps: [
          'Tap on any product card in the Product List to open its detail screen.',
          'Details shown include: name, category, unit, current quantity, minimum quantity, location, storage type, expiry date, defrost date, and description.',
          'The product\'s QR code or barcode is also displayed here.',
          'Stock movement history for that product is visible on this screen.',
        ],
      ),
      _HelpTopic(
        title: 'Creating a New Product',
        steps: [
          'Open the Drawer and tap "Create Product" under the Inventory section.',
          'Fill in the required fields: Product Name, Category, Unit, and Quantity.',
          'Optionally add: Description, Minimum Quantity, Expiry Date, Defrost Date, Location, and Storage Type.',
          'Tap the "Save" button to create the product.',
          'The new product will immediately appear in the Product List.',
        ],
      ),
      _HelpTopic(
        title: 'Deleting a Product',
        steps: [
          'On the Product List, swipe a product card to the left.',
          'A red delete button will be revealed — tap it.',
          'Confirm the deletion in the confirmation dialog.',
          'This action is permanent. The product and its history will be removed.',
        ],
      ),
      _HelpTopic(
        title: 'Viewing Expired Products',
        steps: [
          'Open the Drawer and tap "Expired Products" under the Inventory section.',
          'This shows all products whose expiry date has already passed.',
          'Each card has a red indicator for quick visual identification.',
          'Review and dispose of or replace these items promptly to ensure food safety.',
        ],
      ),
      _HelpTopic(
        title: 'Viewing Low Stock Items',
        steps: [
          'Open the Drawer and tap "Low Stocks" under the Inventory section.',
          'This shows all products at or below their minimum quantity threshold.',
          'Each card has an orange indicator.',
          'Use this list to identify what needs to be ordered and create a Purchase Order.',
        ],
      ),
      _HelpTopic(
        title: 'Printing a QR Code',
        steps: [
          'Open the Drawer and tap "Print QR Code" under the Inventory section.',
          'Ensure a compatible Bluetooth thermal printer is turned on and paired with your device.',
          'Single Print tab: search for the product, select it, choose print size, then tap "Print".',
          'Batch Print tab: search and select multiple products, then tap "Print All".',
          'Labels will be sent to the printer wirelessly.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Stock Operations',
    description: 'Request, transfer, and receive stock between locations',
    icon: Icons.swap_horiz_rounded,
    color: Color(0xFF43A047),
    topics: [
      _HelpTopic(
        title: 'Requesting Stock',
        steps: [
          'Open the Drawer and tap "Request Stock" under the Stock section.',
          'Select your current location — this is where you want items delivered.',
          'Select the source location — this is where you are requesting items from.',
          'Browse the available products at the source location.',
          'Toggle "Low Stock Only" to filter and show only items you are running low on.',
          'Use the search bar to find a specific product.',
          'Tap the "+" button on a product to add it to your request cart.',
          'In the cart dialog, adjust the quantity and select the appropriate unit.',
          'Tap the cart icon to review all items, then tap "Submit Request" to send.',
        ],
      ),
      _HelpTopic(
        title: 'Dispatching a Stock Transfer',
        steps: [
          'Open the Drawer and tap "Stock Transfer" under the Stock section.',
          'Select the location you are dispatching stock from.',
          'A list of pending transfer requests from other locations will appear.',
          'Each card shows the product name, requested quantity, and destination.',
          'To dispatch with QR: tap "Scan" and scan the product\'s QR code label.',
          'To dispatch manually: tap "Manual", confirm the product selection in the sheet, then confirm.',
          'Once dispatched, the item status changes to "In Transit" until received.',
        ],
      ),
      _HelpTopic(
        title: 'Receiving Stock',
        steps: [
          'Open the Drawer and tap "Receive Stock" under the Stock section.',
          'Select the location you are receiving stock into.',
          'A list of incoming items currently "In Transit" will appear.',
          'Each card shows the product name, expected quantity, and the sending location.',
          'Items with expiry or defrost dates are shown with colored date chips.',
          'To receive with QR: tap "Scan" and scan the product\'s QR code.',
          'To receive manually: tap "Manual" and confirm the receipt in the dialog.',
          'Once confirmed, the stock quantity is added to your location\'s inventory.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Purchases',
    description: 'Suppliers, purchase orders, and procurement',
    icon: Icons.receipt_long_outlined,
    color: Color(0xFFFB8A0D),
    topics: [
      _HelpTopic(
        title: 'Managing Suppliers',
        steps: [
          'Open the Drawer and tap "Suppliers" under the Purchases section.',
          'All existing suppliers are listed here.',
          'Tap the "+" button to add a new supplier — enter their name and details.',
          'Tap an existing supplier to edit their information.',
          'Suppliers are linked to products and appear when creating purchase orders.',
        ],
      ),
      _HelpTopic(
        title: 'Viewing Purchases',
        steps: [
          'Open the Drawer and tap "Purchases" under the Purchases section.',
          'All purchase orders are listed with their status, date, and item count.',
          'Tap a purchase order to view its full item breakdown.',
          'Statuses include: Pending, Partially Received, and Completed.',
          'Pull down to refresh the list.',
        ],
      ),
      _HelpTopic(
        title: 'Creating a Purchase Order',
        steps: [
          'Open the Drawer and tap "Purchase Order" under the Purchases section.',
          'Select the location this order is for, or choose "All Locations".',
          'Auto-generate: tap the "Auto-Generate" button to automatically populate items based on low-stock products.',
          'Manual add: tap the "+" icon, search for a product, and select it.',
          'For each item, assign a supplier, enter the quantity, and confirm the unit.',
          'Uncheck items you do not want to include in this order.',
          'Add any optional notes or instructions in the notes field.',
          'Tap "Submit Order" to finalize and send the purchase order.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Manage',
    description: 'Categories, locations, storage types, and units',
    icon: Icons.tune_rounded,
    color: Color(0xFFA550B3),
    topics: [
      _HelpTopic(
        title: 'Managing Categories',
        steps: [
          'Open the Drawer and tap "Categories" under the Manage section.',
          'Tap "+" to add a new product category (e.g., Dairy, Meat, Dry Goods).',
          'Enter the category name and save.',
          'Categories are used when creating or editing products.',
          'Tap an existing category to rename or delete it.',
        ],
      ),
      _HelpTopic(
        title: 'Managing Locations',
        steps: [
          'Open the Drawer and tap "Locations" under the Manage section.',
          'Tap "+" to add a new location (e.g., Main Kitchen, Storage Room, Bar).',
          'Locations represent physical areas within your establishment.',
          'They are used when assigning products and performing all stock operations.',
          'Tap an existing location to edit its name or delete it.',
        ],
      ),
      _HelpTopic(
        title: 'Managing Storage Types',
        steps: [
          'Open the Drawer and tap "Storage" under the Manage section.',
          'Tap "+" to add a storage type (e.g., Freezer, Refrigerator, Dry Storage, Shelf).',
          'Storage types are attached to products to indicate how they must be stored.',
          'Tap an existing storage type to rename or remove it.',
        ],
      ),
      _HelpTopic(
        title: 'Managing Units of Measurement',
        steps: [
          'Open the Drawer and tap "Units" under the Manage section.',
          'Tap "+" to add a measurement unit (e.g., kg, L, pcs, boxes, bags).',
          'Units are used when specifying quantities during product creation and stock operations.',
          'Tap an existing unit to edit or delete it.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Admin & Reporting',
    description: 'Analytics, user management, and roles (Admin/Manager only)',
    icon: Icons.admin_panel_settings_outlined,
    color: Color(0xFFE53935),
    topics: [
      _HelpTopic(
        title: 'Viewing Reports & Analytics',
        steps: [
          'Open the Drawer and tap "Reports & Analytics" under the Admin section.',
          'This screen is only visible to users with Admin or Manager roles.',
          'Inventory health KPI cards are displayed at the top.',
          'Scroll down to see purchase order breakdowns by status.',
          'The Suppliers section shows active suppliers with associated order counts.',
          'Low Stock and Expired sections list all items currently needing attention.',
          'Pull down to refresh all report data.',
        ],
      ),
      _HelpTopic(
        title: 'Managing Users',
        steps: [
          'Open the Drawer and tap "User Management" under the Admin section.',
          'This screen is only accessible to Admin and Manager roles.',
          'The list shows all users registered under your establishment.',
          'Tap the "+" FAB button to add or invite a new user.',
          'Enter the new user\'s name, email, and assign them a role.',
          'Tap an existing user to edit their details or deactivate their account.',
          'Roles determine which features and sections a user can access.',
        ],
      ),
      _HelpTopic(
        title: 'Managing Roles & Permissions',
        steps: [
          'Open the Drawer and tap "Roles & Permissions" under the Admin section.',
          'This screen is only accessible to Admin users.',
          'Existing roles are listed (e.g., Admin, Manager, Staff).',
          'Tap a role to view and modify its assigned permissions.',
          'Permissions control which modules and actions are allowed per role.',
          'Tap "+" to create a completely custom role with specific permission sets.',
          'Permission changes take effect immediately for all users assigned that role.',
        ],
      ),
    ],
  ),
  _HelpCategory(
    title: 'Account & Settings',
    description: 'Profile, notifications, theme, and alerts preferences',
    icon: Icons.manage_accounts_outlined,
    color: Color(0xFF546E7A),
    topics: [
      _HelpTopic(
        title: 'Updating Your Profile',
        steps: [
          'Open the Drawer and tap "Profile" near the bottom.',
          'Your name, email, and current role(s) are displayed.',
          'Tap the edit icon or the edit button to update your name or other details.',
          'Save your changes to update your profile.',
        ],
      ),
      _HelpTopic(
        title: 'Viewing Notifications',
        steps: [
          'Tap the bell icon (🔔) in the top-right corner of the Dashboard.',
          'The Notifications screen shows all stock and expiry alerts.',
          'Unread notifications are visually highlighted.',
          'Tap "Mark all as read" (when available) to clear all unread indicators.',
          'Pull down to refresh the notification list.',
          'An empty state ("All clear!") means no active alerts at this time.',
        ],
      ),
      _HelpTopic(
        title: 'Changing App Theme & Appearance',
        steps: [
          'Open the Drawer and tap "App Settings".',
          'Under "Appearance", toggle "Dark Mode" to switch to a dark interface.',
          'Tap any colored circle swatch under "Theme Color" to change the accent color.',
          'Theme changes apply instantly across the entire app.',
        ],
      ),
      _HelpTopic(
        title: 'Configuring Alert Preferences',
        steps: [
          'Open the Drawer and tap "App Settings".',
          'Under "Alerts & Warnings", toggle "Low Stock Alerts" to show or hide low-stock warnings on the Dashboard.',
          'Toggle "Expiry Alerts" to show or hide expiry warnings.',
          'Disabling an alert type removes it from the Dashboard and Notifications — it does not delete the actual data.',
        ],
      ),
      _HelpTopic(
        title: 'Logging Out',
        steps: [
          'Open the side Drawer by tapping the menu icon (☰).',
          'Scroll to the bottom of the menu and tap "Logout" (shown in red).',
          'A confirmation dialog will appear.',
          'Tap "Logout" to confirm — you will be returned to the Login screen.',
          'Your session and local data will be cleared on logout.',
        ],
      ),
    ],
  ),
];

// ── Screen ─────────────────────────────────────────────────────────────────────

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_HelpCategory> get _filtered {
    if (_query.isEmpty) return _categories;
    final q = _query.toLowerCase();
    return _categories
        .map((cat) {
          final matchedTopics = cat.topics.where((t) {
            return t.title.toLowerCase().contains(q) ||
                t.steps.any((s) => s.toLowerCase().contains(q)) ||
                cat.title.toLowerCase().contains(q);
          }).toList();
          if (matchedTopics.isEmpty) return null;
          return _HelpCategory(
            title: cat.title,
            description: cat.description,
            icon: cat.icon,
            color: cat.color,
            topics: matchedTopics,
          );
        })
        .whereType<_HelpCategory>()
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: Column(
        children: [
          // ── Search bar ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'Search help topics...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                      color: Theme.of(context).primaryColor, width: 1.5),
                ),
              ),
            ),
          ),

          // ── Content ──────────────────────────────────────────────────────
          Expanded(
            child: filtered.isEmpty
                ? _EmptySearch(query: _query)
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 32),
                    itemCount: filtered.length + (_query.isEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_query.isEmpty && index == 0) {
                        return const _IntroCard();
                      }
                      final catIndex = _query.isEmpty ? index - 1 : index;
                      return _CategorySection(
                          category: filtered[catIndex]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ── Intro card ─────────────────────────────────────────────────────────────────

class _IntroCard extends StatelessWidget {
  const _IntroCard();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: isDark ? 0.15 : 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: primary.withValues(alpha: 0.2), width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.help_outline_rounded,
                  color: primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'How can we help?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Browse the categories below for step-by-step guides on every feature of Kitchen Track. Use the search bar to quickly find a specific topic.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? Colors.grey[400]
                          : Colors.grey[600],
                      height: 1.4,
                    ),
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

// ── Category section ───────────────────────────────────────────────────────────

class _CategorySection extends StatelessWidget {
  final _HelpCategory category;
  const _CategorySection({required this.category});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    Icon(category.icon, size: 16, color: category.color),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: category.color,
                        letterSpacing: 0.2,
                      ),
                    ),
                    Text(
                      category.description,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Topics card
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(14),
            elevation: 0.5,
            shadowColor: Colors.black12,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Column(
                children: [
                  for (int i = 0; i < category.topics.length; i++) ...[
                    if (i > 0)
                      const Divider(
                          height: 1, indent: 16, endIndent: 16),
                    _TopicTile(
                      topic: category.topics[i],
                      accentColor: category.color,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Topic tile (expandable) ────────────────────────────────────────────────────

class _TopicTile extends StatelessWidget {
  final _HelpTopic topic;
  final Color accentColor;
  const _TopicTile({required this.topic, required this.accentColor});

  @override
  Widget build(BuildContext context) {
    return Theme(
      // Remove default expansion tile divider
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: accentColor,
        collapsedIconColor: Colors.grey[400],
        title: Text(
          topic.title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        children: [
          const SizedBox(height: 4),
          for (int i = 0; i < topic.steps.length; i++)
            _StepItem(
              number: i + 1,
              text: topic.steps[i],
              accentColor: accentColor,
              isLast: i == topic.steps.length - 1,
            ),
        ],
      ),
    );
  }
}

// ── Step item ──────────────────────────────────────────────────────────────────

class _StepItem extends StatelessWidget {
  final int number;
  final String text;
  final Color accentColor;
  final bool isLast;

  const _StepItem({
    required this.number,
    required this.text,
    required this.accentColor,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Connector column: number bubble + vertical line
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: accentColor.withValues(alpha: 0.15),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Step text
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                  top: 3, bottom: isLast ? 0 : 10),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: isDark ? Colors.grey[300] : Colors.grey[700],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Empty search state ─────────────────────────────────────────────────────────

class _EmptySearch extends StatelessWidget {
  final String query;
  const _EmptySearch({required this.query});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded,
                size: 56, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              'No results for "$query"',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Try different keywords or browse\nthe categories below.',
              style: TextStyle(fontSize: 13, color: Colors.grey[400]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
