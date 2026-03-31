import 'package:flutter/material.dart';
import 'package:kitchen_track/providers/inventory/scan_controller.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

class ScanItem extends StatefulWidget {
  const ScanItem({super.key});

  @override
  State<ScanItem> createState() => _ScanItemState();
}

class _ScanItemState extends State<ScanItem> {
  bool _handled = false;

  void _handleBarcode(BarcodeCapture capture) {
    if (_handled) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null) return;

    _handled = true;
    context.read<ScanController>().setBarcode(barcode);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final barcode = context.watch<ScanController>().barcode;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Product Barcode/QR Code')),
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(onDetect: _handleBarcode),

          /// Bottom preview
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 100,
              color: Colors.black54,
              child: Center(
                child: Text(
                  barcode?.displayValue ?? 'Scan something!',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
