class StockItemModel {
  String itemName;
  String? unitMeasurement;
  String? location;
  double qty;

  StockItemModel({
    required this.itemName,
    required this.unitMeasurement,
    this.location,
    required this.qty,
  });
}
