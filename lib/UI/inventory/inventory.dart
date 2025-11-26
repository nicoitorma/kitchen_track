import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:kitchen_track/UI/homepage/components/custom_appbar.dart';
import 'package:kitchen_track/UI/homepage/components/drawer_menu.dart';
import 'package:kitchen_track/UI/inventory/components/search_field.dart';
import 'package:kitchen_track/UI/inventory/components/stock_item_card.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/stock_item_model.dart';

class Inventory extends StatefulWidget {
  const Inventory({super.key});

  @override
  State<Inventory> createState() => _InventoryState();
}

class _InventoryState extends State<Inventory> {
  List<StockItemModel> fakeData = [
    StockItemModel(itemName: 'Item 1', unitMeasurement: 'kgs', qty: 2),
    StockItemModel(itemName: 'Item 2', unitMeasurement: 'kgs', qty: 4),
    StockItemModel(itemName: 'Item 3', unitMeasurement: 'kgs', qty: 6),
    StockItemModel(itemName: 'Item 4', unitMeasurement: 'kgs', qty: 8),
    StockItemModel(itemName: 'Item 5', unitMeasurement: 'kgs', qty: 10),
    StockItemModel(itemName: 'Item 6', unitMeasurement: 'kgs', qty: 12),
    StockItemModel(itemName: 'Item 7', unitMeasurement: 'trays', qty: 14),
    StockItemModel(itemName: 'Item 8', unitMeasurement: 'lt', qty: 16),
    StockItemModel(itemName: 'Item 9', unitMeasurement: 'ml', qty: 4),
  ];

  List<DropdownMenuEntry> location = [
    DropdownMenuEntry(value: 'Location 1', label: 'Location 1'),
    DropdownMenuEntry(value: 'Location 2', label: 'Location 2'),
    DropdownMenuEntry(value: 'Location 3', label: 'Location 3'),
  ];

  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: DrawerMenu(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(appPadding),
          child: Column(
            children: [
              CustomAppbar(),
              Gap(10),
              SearchField(),
              Gap(10),
              DropdownMenu(
                width: double.infinity,
                hintText: 'Location',
                leadingIcon: const Icon(Icons.location_on, color: primaryColor),
                inputDecorationTheme: InputDecorationTheme(
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                dropdownMenuEntries: location
                    .map<DropdownMenuEntry>(
                      (e) => DropdownMenuEntry(value: e.value, label: e.label),
                    )
                    .toList(),
              ),
              Gap(10),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: fakeData.length,
                  itemBuilder: (context, index) {
                    return StockItemCard(item: fakeData[index]);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                title: Text('Add New Item'),
                content: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter a name'
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Item Name',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Gap(10),
                      TextFormField(
                        keyboardType: TextInputType.number,
                        validator: (value) => value == null || value.isEmpty
                            ? 'Please enter quantity'
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Quantity',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      Gap(10),
                      DropdownMenu(
                        width: double.infinity,
                        hintText: 'Location',
                        leadingIcon: const Icon(
                          Icons.location_on,
                          color: primaryColor,
                        ),
                        inputDecorationTheme: InputDecorationTheme(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        dropdownMenuEntries: location
                            .map<DropdownMenuEntry>(
                              (e) => DropdownMenuEntry(
                                value: e.value,
                                label: e.label,
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(onPressed: () {}, child: Text('Add Item')),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel'),
                  ),
                ],
              );
            },
          );
        },
        child: Icon(Icons.add),
      ),
    );
  }
}
