import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/stock_item_model.dart';

class StockItemCard extends StatelessWidget {
  const StockItemCard({super.key, required this.item});

  final StockItemModel item;
  final int criticalItemCount = 2;
  final int healthyItemCount = 5;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
      child: Material(
        elevation: 5,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Todo: Critical Stock'))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: item.qty <= criticalItemCount
                        ? Colors.red.shade700
                        : item.qty >= healthyItemCount
                        ? Colors.green
                        : Colors.yellow.shade800,
                    width: 5,
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.all(appPadding),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.itemName,
                            style: TextStyle(
                              fontSize: 18,
                              overflow: TextOverflow.visible,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'SKU: A1 | Cool Room',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                    Gap(20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${item.qty.toInt().toString()} ${item.unitMeasurement}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: item.qty <= criticalItemCount
                                  ? Colors.red.shade700
                                  : item.qty >= healthyItemCount
                                  ? Colors.green
                                  : Colors.yellow.shade800,
                            ),
                          ),
                          if (item.qty <= criticalItemCount)
                            Text(
                              'Critical',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, color: Colors.red),
                            ),
                          if (item.qty < healthyItemCount &&
                              item.qty > criticalItemCount)
                            Text(
                              'Low',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.yellow.shade800,
                              ),
                            ),
                          if (item.qty >= healthyItemCount)
                            Text(
                              'Healthy',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.green,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
