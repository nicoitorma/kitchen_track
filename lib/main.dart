import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/homepage/dashboard.dart';
import 'package:kitchen_track/UI/inventory/inventory.dart';
import 'package:kitchen_track/UI/orders/orders.dart';
import 'package:kitchen_track/providers/homepage/homepage_providers.dart';
import 'package:provider/provider.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  int _currentIndex = 0; // Tracks the currently selected tab

  final List<Widget> _children = [Dashboard(), Inventory(), Orders()];

  void onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => HomepageProviders()),
      ],
      child: MaterialApp(
        title: 'Kitchen Track',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: false,
          colorScheme: ColorScheme.fromSwatch(),
          primarySwatch: Colors.blue,
          scaffoldBackgroundColor: Colors.white,
          fontFamily: 'Poppins',
        ),
        home: Scaffold(
          body: _children[_currentIndex],
          bottomNavigationBar: BottomNavigationBar(
            onTap: (value) {
              setState(() {
                _currentIndex = value;
              });
            },
            currentIndex: _currentIndex,
            items: [
              BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_rounded),
                label: 'Dashboard',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.inventory_2_rounded),
                label: 'Inventory',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.list_rounded),
                label: 'Orders',
              ),
            ],
          ),
        ),

        routes: {'/dashboard': (context) => const Dashboard()},
      ),
    );
  }
}
