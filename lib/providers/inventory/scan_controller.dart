import 'package:flutter/material.dart';
import 'package:kitchen_track/models/scan_result.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScanController extends ChangeNotifier {
  Barcode? _barcode;
  ScanResult? _scanResult;

  Barcode? get barcode => _barcode;
  ScanResult? get scanResult => _scanResult;

  void setBarcode(Barcode barcode) {
    _barcode = barcode;
    _scanResult = ScanResult(barcode.rawValue ?? '', barcode.type);
    notifyListeners();
  }

  void clear() {
    _barcode = null;
    _scanResult = null;
    notifyListeners();
  }
}
