import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart';
import 'package:kitchen_track/UI/inventory/create_product.dart';
import 'package:kitchen_track/UI/print_qr/print_qr_screen.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:kitchen_track/providers/inventory/create_product_provider.dart';
import 'package:provider/provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _photoIndex = 0;

  Product get p => widget.product;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = p.statusColor;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: p.imageUrls.isNotEmpty ? 280 : 0,
            pinned: true,
            backgroundColor: statusColor,
            foregroundColor: Colors.white,
            title: Text(
              p.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit_rounded),
                tooltip: 'Edit product',
                onPressed: () async {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider(
                        create: (_) => CreateProductProvider(),
                        child: CreateProductScreen(initialProduct: p),
                      ),
                    ),
                  );
                  if (updated == true && context.mounted) {
                    Navigator.pop(context, true);
                  }
                },
              ),
              const SizedBox(width: 4),
            ],
            flexibleSpace: p.imageUrls.isNotEmpty
                ? FlexibleSpaceBar(
                    background: _ImageCarousel(
                      urls: p.imageUrls,
                      currentIndex: _photoIndex,
                      onPageChanged: (i) => setState(() => _photoIndex = i),
                      statusColor: statusColor,
                    ),
                  )
                : null,
          ),

          // ── Body ─────────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Status + Qty card ───────────────────────────────────
                  _StockCard(p: p),

                  const SizedBox(height: 16),

                  // ── Classification ──────────────────────────────────────
                  _Section(
                    title: 'Classification',
                    children: [
                      _InfoRow(
                        icon: Icons.category_outlined,
                        label: 'Category',
                        value: p.categoryName,
                      ),
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: 'Location',
                        value: p.locationName,
                      ),
                      _InfoRow(
                        icon: Icons.shelves,
                        label: 'Storage',
                        value: p.storageName,
                      ),
                      _InfoRow(
                        icon: Icons.straighten_rounded,
                        label: 'Unit',
                        value: p.unitName,
                      ),
                      _InfoRow(
                        icon: Icons.local_shipping_outlined,
                        label: 'Supplier',
                        value: p.supplierName,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Dates ───────────────────────────────────────────────
                  _Section(
                    title: 'Dates',
                    children: [
                      _InfoRow(
                        icon: Icons.event_outlined,
                        label: 'Expiry',
                        value: p.expiry != null
                            ? DateFormat('dd MMM yyyy').format(p.expiry!)
                            : null,
                        valueColor: p.isExpired ? Colors.red : null,
                        suffix: p.isExpired
                            ? _Badge(label: 'Expired', color: Colors.red)
                            : null,
                      ),
                      _InfoRow(
                        icon: Icons.ac_unit_rounded,
                        label: 'Defrost Date',
                        value: p.defrostDate != null
                            ? DateFormat('dd MMM yyyy').format(p.defrostDate!)
                            : null,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Identification ──────────────────────────────────────
                  _Section(
                    title: 'Identification',
                    children: [
                      _InfoRow(
                        icon: Icons.fingerprint_rounded,
                        label: 'UID',
                        value: p.uid,
                        monospace: true,
                        copyable: p.uid != null,
                      ),
                      _InfoRow(
                        icon: Icons.qr_code_rounded,
                        label: 'QR Identifier',
                        value: p.qrIdentifier,
                        monospace: true,
                      ),
                      _InfoRow(
                        icon: Icons.barcode_reader,
                        label: 'Barcode',
                        value: p.barcode,
                        monospace: true,
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Additional ──────────────────────────────────────────
                  _Section(
                    title: 'Additional',
                    children: [
                      _InfoRow(
                        icon: Icons.person_outline_rounded,
                        label: 'Prepared By',
                        value: p.preparedBy,
                      ),
                      _InfoRow(
                        icon: Icons.person_add_outlined,
                        label: 'Added By',
                        value: p.addedBy,
                      ),
                      if (p.description != null &&
                          p.description!.isNotEmpty) ...[
                        const _SectionDivider(),
                        _HtmlDescription(html: p.description!),
                      ],
                    ],
                  ),

                  const SizedBox(height: 24),

                  // ── Print QR button ─────────────────────────────────────
                  if (p.uid != null && p.uid!.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).primaryColor,
                          side: BorderSide(
                            color: Theme.of(context).primaryColor,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PrintQrScreen(initialProduct: p),
                          ),
                        ),
                        icon: const Icon(Icons.print_rounded),
                        label: const Text('Print QR Label'),
                      ),
                    ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Image carousel ────────────────────────────────────────────────────────────

class _ImageCarousel extends StatelessWidget {
  final List<String> urls;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final Color statusColor;

  const _ImageCarousel({
    required this.urls,
    required this.currentIndex,
    required this.onPageChanged,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: urls.length,
          onPageChanged: onPageChanged,
          itemBuilder: (_, i) => Image.network(
            urls[i],
            fit: BoxFit.cover,
            loadingBuilder: (_, child, progress) => progress == null
                ? child
                : Container(
                    color: statusColor.withValues(alpha: 0.2),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
            errorBuilder: (_, __, ___) => Container(
              color: Colors.grey[200],
              child: const Icon(
                Icons.broken_image_outlined,
                size: 48,
                color: Colors.grey,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            height: 60,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black45, Colors.transparent],
              ),
            ),
          ),
        ),
        if (urls.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                urls.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == currentIndex ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == currentIndex ? Colors.white : Colors.white54,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Stock card ────────────────────────────────────────────────────────────────

class _StockCard extends StatelessWidget {
  final Product p;
  const _StockCard({required this.p});

  @override
  Widget build(BuildContext context) {
    final color = p.statusColor;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quantity',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: _fmt(p.qty),
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    if (p.unitName != null)
                      TextSpan(
                        text: ' ${p.unitName}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: color.withValues(alpha: 0.8),
                        ),
                      ),
                  ],
                ),
              ),
              if (p.qtyAlert > 0)
                Text(
                  'Alert at ${_fmt(p.qtyAlert)} ${p.unitName ?? ''}',
                  style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Text(
              p.statusLabel,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

// ── Section wrapper ───────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final visible = children.where((w) {
      if (w is _InfoRow) return w.value != null;
      return true;
    }).toList();

    if (visible.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Text(
              title.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.grey[400],
                letterSpacing: 1.1,
              ),
            ),
          ),
          const Divider(height: 1),
          ...visible.asMap().entries.map((e) {
            final isLast = e.key == visible.length - 1;
            final isInfoRow = e.value is _InfoRow;
            return Column(
              children: [
                e.value,
                if (!isLast && isInfoRow) const Divider(height: 1, indent: 44),
              ],
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 14, endIndent: 14);
}

// ── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final bool monospace;
  final bool copyable;
  final Color? valueColor;
  final Widget? suffix;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.monospace = false,
    this.copyable = false,
    this.valueColor,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    if (value == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey[400]),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey[500]),
            ),
          ),
          Expanded(
            child: Text(
              value!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color:
                    valueColor ?? Theme.of(context).textTheme.bodyMedium?.color,
                fontFamily: monospace ? 'monospace' : null,
              ),
            ),
          ),
          if (suffix != null) ...[const SizedBox(width: 8), suffix!],
          if (copyable)
            GestureDetector(
              onTap: () {
                Clipboard.setData(ClipboardData(text: value!));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$label copied'),
                    duration: const Duration(seconds: 1),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: Icon(
                Icons.copy_rounded,
                size: 14,
                color: Colors.grey[400],
              ),
            ),
        ],
      ),
    );
  }
}

// ── HTML description (Summernote) ─────────────────────────────────────────────

class _HtmlDescription extends StatelessWidget {
  final String html;
  const _HtmlDescription({required this.html});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notes_rounded, size: 16, color: Colors.grey[400]),
              const SizedBox(width: 12),
              Text(
                'Description',
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Html(
            data: html,
            style: {
              'body': Style(
                margin: Margins.zero,
                padding: HtmlPaddings.zero,
                fontSize: FontSize(13),
                color: Theme.of(context).textTheme.bodyMedium?.color,
              ),
              'p': Style(margin: Margins.only(bottom: 6)),
              'ul': Style(margin: Margins.only(left: 16, bottom: 4)),
              'ol': Style(margin: Margins.only(left: 16, bottom: 4)),
            },
          ),
        ],
      ),
    );
  }
}

// ── Badge ─────────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
