import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class Orders extends StatefulWidget {
  const Orders({super.key});

  @override
  State<Orders> createState() => _OrdersState();
}

class _OrdersState extends State<Orders> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Orders', style: TextStyle(color: Colors.black)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.shopping_cart_rounded, size: 100, color: Colors.grey),
              Gap(10),
              Text(
                'Orders and Requisitions',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Gap(10),
              Text(
                'Track pending orders and create new purchase requests for suppliers.',
                style: Theme.of(context).textTheme.labelMedium,
                textAlign: TextAlign.center,
              ),
              Gap(10),
              ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Not created yet.'))),
                child: Text('+ New Order'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
