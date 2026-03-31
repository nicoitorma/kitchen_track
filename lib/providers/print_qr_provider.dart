import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:kitchen_track/config.dart';
import 'package:kitchen_track/models/product_model.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';

// ── Label size model ──────────────────────────────────────────────────────────

class LabelSize {
  final String name;
  final int widthMm;
  final int heightMm;

  const LabelSize(this.name, this.widthMm, this.heightMm);
}

// ── Provider ──────────────────────────────────────────────────────────────────

class PrintQrProvider extends ChangeNotifier {
  // ── Label sizes ─────────────────────────────────────────────────────────────
  static const List<LabelSize> labelSizes = [
    // Brother QL-700 die-cut labels
    LabelSize('QL-700: 29×62 mm (DK-11209)', 29, 62),
    LabelSize('QL-700: 62×62 mm (DK-11218 sq)', 62, 62),
    LabelSize('QL-700: 62×100 mm (DK-11202)', 62, 100),
    LabelSize('QL-700: 25×25 mm (DK-11218 sm)', 25, 25),
    LabelSize('QL-700: 29×90 mm (DK-11201)', 29, 90),
    // Generic thermal labels
    LabelSize('40 × 30 mm', 40, 30),
    LabelSize('50 × 30 mm', 50, 30),
    LabelSize('57 × 40 mm', 57, 40),
    LabelSize('62 × 29 mm', 62, 29),
    LabelSize('32 × 25 mm', 32, 25),
    LabelSize('A4 (210 × 297 mm)', 210, 297),
  ];

  LabelSize selectedSize = labelSizes[0];
  bool showName = true;
  bool showExpiry = true;
  bool showCategory = false;
  bool showQty = false;
  int copies = 1;

  void setSize(LabelSize s) {
    selectedSize = s;
    notifyListeners();
  }

  void toggleShowName(bool v) {
    showName = v;
    notifyListeners();
  }

  void toggleShowExpiry(bool v) {
    showExpiry = v;
    notifyListeners();
  }

  void toggleShowCategory(bool v) {
    showCategory = v;
    notifyListeners();
  }

  void toggleShowQty(bool v) {
    showQty = v;
    notifyListeners();
  }

  void setCopies(int v) {
    copies = v.clamp(1, 99);
    notifyListeners();
  }

  // ── Product search (single mode) ─────────────────────────────────────────────
  List<Product> searchResults = [];
  bool isSearching = false;
  Product? selectedProduct;

  void selectProduct(Product p) {
    selectedProduct = p;
    searchResults = [];
    notifyListeners();
  }

  void clearProduct() {
    selectedProduct = null;
    searchResults = [];
    notifyListeners();
  }

  Future<void> searchProducts(
    String query,
    Map<String, String> headers,
  ) async {
    if (query.trim().isEmpty) {
      searchResults = [];
      notifyListeners();
      return;
    }

    isSearching = true;
    notifyListeners();

    try {
      final uri = Uri.parse(
        '${AppConfig.apiBase}/quick-scan/search',
      ).replace(queryParameters: {'q': query.trim(), 'per_page': '15'});

      final resp = await http.get(
        uri,
        headers: {...headers, 'Accept': 'application/json'},
      );

      if (resp.statusCode == 200) {
        final List raw = (jsonDecode(resp.body)['data'] as List?) ?? [];
        searchResults =
            raw
                .map((e) => Product.fromJson(e as Map<String, dynamic>))
                .toList();
      }
    } catch (e) {
      debugPrint('[PRINT_QR] search error: $e');
    }

    isSearching = false;
    notifyListeners();
  }

  // ── Batch mode ───────────────────────────────────────────────────────────────

  List<Product> _allProducts = [];
  bool isLoadingAll = false;
  String? loadAllError;

  /// Products grouped by category name.
  Map<String, List<Product>> get productsByCategory {
    final map = <String, List<Product>>{};
    for (final p in _allProducts) {
      final cat = p.categoryName ?? 'Uncategorized';
      map.putIfAbsent(cat, () => []).add(p);
    }
    // Sort each category list by name
    for (final list in map.values) {
      list.sort((a, b) => a.name.compareTo(b.name));
    }
    return map;
  }

  /// Sorted category keys.
  List<String> get categoryKeys {
    final keys = productsByCategory.keys.toList()..sort();
    // Move 'Uncategorized' to end
    if (keys.remove('Uncategorized')) keys.add('Uncategorized');
    return keys;
  }

  /// IDs of products selected for batch printing.
  final Set<int> selectedProductIds = {};

  List<Product> get selectedProducts =>
      _allProducts
          .where(
            (p) =>
                selectedProductIds.contains(p.id) &&
                p.uid != null &&
                p.uid!.isNotEmpty,
          )
          .toList();

  bool get hasProductsLoaded => _allProducts.isNotEmpty;

  /// Fetch all products across all pages.
  Future<void> fetchAllProducts(Map<String, String> headers) async {
    isLoadingAll = true;
    loadAllError = null;
    _allProducts = [];
    selectedProductIds.clear();
    notifyListeners();

    try {
      int page = 1;
      int lastPage = 1;

      do {
        final uri = Uri.parse('${AppConfig.apiBase}/products').replace(
          queryParameters: {
            'page': '$page',
            'per_page': '100',
          },
        );

        final resp = await http.get(
          uri,
          headers: {...headers, 'Accept': 'application/json'},
        );

        if (resp.statusCode != 200) {
          throw Exception('HTTP ${resp.statusCode}');
        }

        final body = jsonDecode(resp.body);
        final List raw = body is List ? body : (body['data'] as List? ?? []);
        final rawLastPage = body['meta']?['last_page'];
        lastPage = rawLastPage is double
            ? rawLastPage.toInt()
            : int.tryParse(rawLastPage?.toString() ?? '') ?? 1;

        _allProducts.addAll(
          raw.map((e) => Product.fromJson(e as Map<String, dynamic>)),
        );

        page++;
      } while (page <= lastPage);
    } catch (e) {
      loadAllError = 'Failed to load products: $e';
      debugPrint('[PRINT_QR] fetchAll error: $e');
    }

    isLoadingAll = false;
    notifyListeners();
  }

  void toggleProduct(int id) {
    if (selectedProductIds.contains(id)) {
      selectedProductIds.remove(id);
    } else {
      selectedProductIds.add(id);
    }
    notifyListeners();
  }

  void toggleCategory(List<Product> products) {
    final allSelected = products.every((p) => selectedProductIds.contains(p.id));
    if (allSelected) {
      for (final p in products) {
        selectedProductIds.remove(p.id);
      }
    } else {
      for (final p in products) {
        selectedProductIds.add(p.id);
      }
    }
    notifyListeners();
  }

  void selectAllProducts() {
    for (final p in _allProducts) {
      selectedProductIds.add(p.id);
    }
    notifyListeners();
  }

  void clearAllSelected() {
    selectedProductIds.clear();
    notifyListeners();
  }

  bool isCategoryFullySelected(List<Product> products) =>
      products.isNotEmpty &&
      products.every((p) => selectedProductIds.contains(p.id));

  bool isCategoryPartiallySelected(List<Product> products) =>
      products.any((p) => selectedProductIds.contains(p.id)) &&
      !isCategoryFullySelected(products);

  // ── Bluetooth (print_bluetooth_thermal) ──────────────────────────────────────
  List<BluetoothInfo> btDevices = [];
  BluetoothInfo? connectedDevice;
  bool isLoadingDevices = false;
  bool isConnecting = false;
  bool isPrinting = false;
  String? btError;

  bool get isConnected => connectedDevice != null;

  Future<void> loadPairedDevices() async {
    isLoadingDevices = true;
    btError = null;
    notifyListeners();

    try {
      btDevices = await PrintBluetoothThermal.pairedBluetooths;
      if (btDevices.isEmpty) {
        btError =
            'No paired Bluetooth devices found.\nPair your printer in Android Settings → Bluetooth first.';
      }
    } catch (e) {
      btError =
          'Could not list devices. Check Bluetooth is on and permission is granted.';
      debugPrint('[PRINT_QR] loadPaired error: $e');
    }

    isLoadingDevices = false;
    notifyListeners();
  }

  Future<bool> connectDevice(BluetoothInfo device) async {
    isConnecting = true;
    btError = null;
    notifyListeners();

    try {
      final ok = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.macAdress,
      );
      if (ok) {
        connectedDevice = device;
      } else {
        btError = 'Connection failed. Make sure the printer is on.';
      }
    } catch (e) {
      btError = 'Connection failed: ${e.toString()}';
      debugPrint('[PRINT_QR] connect error: $e');
    }

    isConnecting = false;
    notifyListeners();
    return isConnected;
  }

  Future<void> disconnectDevice() async {
    try {
      await PrintBluetoothThermal.disconnect;
    } catch (_) {}
    connectedDevice = null;
    notifyListeners();
  }

  // ── Bluetooth print (TSPL) — single product ──────────────────────────────────
  Future<bool> printBluetooth(Product product) async {
    if (!isConnected) {
      btError = 'No printer connected';
      notifyListeners();
      return false;
    }
    if (product.uid == null || product.uid!.isEmpty) {
      btError = 'Product has no UID';
      notifyListeners();
      return false;
    }

    isPrinting = true;
    btError = null;
    notifyListeners();

    try {
      final bytes = _buildTsplLabel(product);
      final ok = await PrintBluetoothThermal.writeBytes(bytes);
      if (!ok) btError = 'Printer did not acknowledge. Check connection.';

      isPrinting = false;
      notifyListeners();
      return ok;
    } catch (e) {
      btError = 'Print failed: ${e.toString()}';
      debugPrint('[PRINT_QR] print error: $e');
    }

    isPrinting = false;
    notifyListeners();
    return false;
  }

  /// Batch TSPL print — sends labels for all selected products sequentially.
  Future<bool> printBatchBluetooth() async {
    if (!isConnected) {
      btError = 'No printer connected';
      notifyListeners();
      return false;
    }

    final products = selectedProducts;
    if (products.isEmpty) {
      btError = 'No products selected (or none have a UID)';
      notifyListeners();
      return false;
    }

    isPrinting = true;
    btError = null;
    notifyListeners();

    try {
      for (final product in products) {
        final bytes = _buildTsplLabel(product);
        final ok = await PrintBluetoothThermal.writeBytes(bytes);
        if (!ok) {
          btError = 'Printer did not acknowledge on "${product.name}".';
          isPrinting = false;
          notifyListeners();
          return false;
        }
      }
      isPrinting = false;
      notifyListeners();
      return true;
    } catch (e) {
      btError = 'Batch print failed: ${e.toString()}';
      debugPrint('[PRINT_QR] batch print error: $e');
    }

    isPrinting = false;
    notifyListeners();
    return false;
  }

  Uint8List _buildTsplLabel(Product product) {
    final w = selectedSize.widthMm;
    final h = selectedSize.heightMm;
    final cellWidth = w <= 40 ? 4 : (w <= 60 ? 5 : 7);

    final buf = StringBuffer();
    buf.write('SIZE $w mm,$h mm\r\n');
    buf.write('GAP 2 mm,0 mm\r\n');
    buf.write('CLS\r\n');

    int y = 10;

    if (showName) {
      final name = product.name.replaceAll('"', "'");
      buf.write('TEXT 10,$y,"3",0,1,1,"$name"\r\n');
      y += 32;
    }

    if (showCategory && product.categoryName != null) {
      final cat = product.categoryName!.replaceAll('"', "'");
      buf.write('TEXT 10,$y,"2",0,1,1,"$cat"\r\n');
      y += 26;
    }

    buf.write('QRCODE 10,$y,M,$cellWidth,A,0,"${product.uid}"\r\n');
    y += cellWidth * 33 + 10;

    if (showExpiry && product.expiry != null) {
      final exp = DateFormat('dd MMM yyyy').format(product.expiry!);
      buf.write('TEXT 10,$y,"2",0,1,1,"Exp: $exp"\r\n');
      y += 26;
    }

    if (showQty) {
      final qty = _fmtQty(product.qty);
      final unit = product.unitName ?? '';
      buf.write('TEXT 10,$y,"2",0,1,1,"Qty: $qty $unit"\r\n');
    }

    buf.write('PRINT $copies\r\n');

    return Uint8List.fromList(utf8.encode(buf.toString()));
  }

  // ── System print (PDF) — single product ──────────────────────────────────────
  Future<void> printSystem(Product product) async {
    if (product.uid == null || product.uid!.isEmpty) return;

    await Printing.layoutPdf(
      name: 'QR - ${product.name}',
      onLayout: (format) async =>
          _buildPdf([product], name: 'QR - ${product.name}'),
    );
  }

  /// Batch PDF — one page per selected product (× copies).
  Future<void> printBatchSystem() async {
    final products = selectedProducts;
    if (products.isEmpty) return;

    await Printing.layoutPdf(
      name: 'QR Batch (${products.length} products)',
      onLayout: (format) async => _buildPdf(products, name: 'QR Batch'),
    );
  }

  Future<Uint8List> _buildPdf(
    List<Product> products, {
    String name = 'QR',
  }) async {
    final isA4 = selectedSize.widthMm > 100;

    final doc = pw.Document();

    final pageFormat = isA4
        ? PdfPageFormat.a4
        : PdfPageFormat(
            selectedSize.widthMm * PdfPageFormat.mm,
            selectedSize.heightMm * PdfPageFormat.mm,
          );

    final qrSize = isA4
        ? 80.0 * PdfPageFormat.mm
        : (selectedSize.heightMm * 0.55) * PdfPageFormat.mm;

    for (final product in products) {
      for (int i = 0; i < copies; i++) {
        doc.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: pw.EdgeInsets.all(
              isA4 ? 10 * PdfPageFormat.mm : 2 * PdfPageFormat.mm,
            ),
            build: (_) => pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (showName)
                  pw.Text(
                    product.name,
                    style: pw.TextStyle(
                      fontSize: isA4 ? 14 : 7,
                      fontWeight: pw.FontWeight.bold,
                    ),
                    textAlign: pw.TextAlign.center,
                  ),
                if (showCategory && product.categoryName != null) ...[
                  pw.SizedBox(height: 2),
                  pw.Text(
                    product.categoryName!,
                    style: pw.TextStyle(fontSize: isA4 ? 10 : 5),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
                pw.SizedBox(height: isA4 ? 8 : 3),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: product.uid!,
                  width: qrSize,
                  height: qrSize,
                ),
                pw.SizedBox(height: isA4 ? 6 : 2),
                pw.Text(
                  product.uid!,
                  style: pw.TextStyle(
                    fontSize: isA4 ? 8 : 5,
                    color: PdfColors.grey600,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
                if (showExpiry && product.expiry != null) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Exp: ${DateFormat('dd MMM yyyy').format(product.expiry!)}',
                    style: pw.TextStyle(fontSize: isA4 ? 10 : 6),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
                if (showQty) ...[
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Qty: ${_fmtQty(product.qty)} ${product.unitName ?? ''}',
                    style: pw.TextStyle(fontSize: isA4 ? 10 : 6),
                    textAlign: pw.TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }

    return doc.save();
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────
  String _fmtQty(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
