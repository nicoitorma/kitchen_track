import 'package:mobile_scanner/mobile_scanner.dart';

class ScanResult {
  final String barcode;
  final BarcodeType type;

  ScanResult(this.barcode, this.type);
}
