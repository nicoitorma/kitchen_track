import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:kitchen_track/UI/inventory/components/search_field.dart';

class Inventory extends StatefulWidget {
  const Inventory({super.key});

  @override
  State<Inventory> createState() => _InventoryState();
}

class _InventoryState extends State<Inventory> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Inventory', style: TextStyle(color: Colors.black)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          children: [
            SearchField(),
            Gap(10),
            Center(child: Text('NOT YET CREATED. NEED COFFEE!')),
          ],
        ),
      ),
    );
  }
}
