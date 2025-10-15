import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:kitchen_track/UI/homepage/components/analytic_cards.dart';
import 'package:kitchen_track/UI/homepage/components/analytic_info_card.dart';
import 'package:kitchen_track/UI/homepage/components/critical_stock_card.dart';
import 'package:kitchen_track/UI/homepage/components/quick_actions/action_cards.dart';
import 'package:kitchen_track/UI/homepage/components/quick_actions/item_cards.dart';
import 'package:kitchen_track/UI/homepage/components/weekly_usage_card.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/data_models/analytic_info_model.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Dashboard', style: TextStyle(color: Colors.black)),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsetsGeometry.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CriticalStockCard(),
              Gap(20),
              AnalyticCards(
                item: [
                  AnalyticInfoCard(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Total items card clicked')),
                    ),
                    info: AnalyticInfo(
                      title: "Total Items",
                      count: 123,
                      svgSrc: "assets/icons/box.svg",
                      color: primaryColor,
                    ),
                  ),
                  AnalyticInfoCard(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Expiry Card clicked')),
                    ),
                    info: AnalyticInfo(
                      title: "Upcoming Expiry",
                      count: 6,
                      svgSrc: "assets/icons/calendar.svg",
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              Gap(10),
              WeeklyUsageCard(),
              Gap(20),
              Text(
                'Quick Actions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Gap(10),
              ActionCards(
                item: [
                  ItemCards(
                    title: 'Scan Item',
                    icon: 'assets/icons/scan.svg',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Scan Item clicked')),
                    ),
                  ),
                  ItemCards(
                    title: 'New Orders',
                    icon: 'assets/icons/order.svg',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('New orders clicked')),
                    ),
                  ),
                  ItemCards(
                    title: 'History',
                    icon: 'assets/icons/history.svg',
                    onPressed: () => ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('History clicked'))),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
