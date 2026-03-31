class StockItemModel {
  String itemName;
  String? unitMeasurement;
  String? location;
  DateTime? createdDate;
  DateTime? expiryDate;
  DateTime? receivedDate;
  DateTime? lastUpdated;
  double qty;

  StockItemModel({
    required this.itemName,
    required this.unitMeasurement,
    this.location,
    this.expiryDate,
    this.createdDate,
    this.receivedDate,
    this.lastUpdated,
    required this.qty,
  });

  Map<String, dynamic> toJson() {
    return {
      'itemName': itemName,
      'unitMeasurement': unitMeasurement,
      'location': location,
      'createdDate': createdDate?.toIso8601String(),
      'expiryDate': expiryDate?.toIso8601String(),
      'receivedDate': receivedDate?.toIso8601String(),
      'lastUpdated': lastUpdated?.toIso8601String(),
      'qty': qty,
    };
  }

  factory StockItemModel.fromJson(Map<String, dynamic> json) {
    return StockItemModel(
      itemName: json['itemName'],
      unitMeasurement: json['unitMeasurement'],
      location: json['location'],
      createdDate: json['createdDate'] != null
          ? DateTime.parse(json['createdDate'])
          : null,
      expiryDate: json['expiryDate'] != null
          ? DateTime.parse(json['expiryDate'])
          : null,
      receivedDate: json['receivedDate'] != null
          ? DateTime.parse(json['receivedDate'])
          : null,
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.parse(json['lastUpdated'])
          : null,
      qty: (json['qty'] as num).toDouble(),
    );
  }
}
