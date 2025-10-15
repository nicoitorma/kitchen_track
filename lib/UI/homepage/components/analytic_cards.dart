import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/constants/responsive.dart';

import 'analytic_info_card.dart';

class AnalyticCards extends StatelessWidget {
  const AnalyticCards({super.key, required this.item});

  final List<AnalyticInfoCard> item;

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return Responsive(
      mobile: AnalyticInfoCardGridView(
        crossAxisCount: size.width < 650 ? 2 : 2,
        childAspectRatio: size.width < 650 ? 2 : 1.5,
        item: item,
      ),
      tablet: AnalyticInfoCardGridView(item: item),
      desktop: AnalyticInfoCardGridView(
        childAspectRatio: size.width < 1400 ? 1.5 : 2.1,
        item: item,
      ),
    );
  }
}

class AnalyticInfoCardGridView extends StatelessWidget {
  const AnalyticInfoCardGridView({
    super.key,
    this.crossAxisCount = 2,
    this.childAspectRatio = 1.4,
    required this.item,
  });

  final int crossAxisCount;
  final double childAspectRatio;
  final List<AnalyticInfoCard> item;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: item.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: appPadding,
        mainAxisSpacing: appPadding,
        mainAxisExtent: 100,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (context, index) => item[index],
    );
  }
}
