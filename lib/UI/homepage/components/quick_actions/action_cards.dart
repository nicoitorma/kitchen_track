import 'package:flutter/material.dart';
import 'package:kitchen_track/UI/homepage/components/quick_actions/item_cards.dart';
import 'package:kitchen_track/constants/responsive.dart';

class ActionCards extends StatelessWidget {
  const ActionCards({super.key, required this.item});

  final List<ItemCards> item;

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return Responsive(
      mobile: ActionCardsGridView(
        crossAxisCount: size.width < 650 ? 3 : 3,
        childAspectRatio: size.width < 650 ? 3 : 1.5,
        item: item,
      ),
      tablet: ActionCardsGridView(item: item),
      desktop: ActionCardsGridView(
        childAspectRatio: size.width < 1400 ? 1.5 : 2.1,
        item: item,
      ),
    );
  }
}

class ActionCardsGridView extends StatelessWidget {
  const ActionCardsGridView({
    super.key,
    this.crossAxisCount = 3,
    this.childAspectRatio = 1.4,
    required this.item,
  });

  final int crossAxisCount;
  final double childAspectRatio;
  final List<ItemCards> item;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: item.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 5,
        mainAxisSpacing: 5,
        mainAxisExtent: 100,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (context, index) => item[index],
    );
  }
}
