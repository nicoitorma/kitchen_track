import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:kitchen_track/constants/constants.dart';

class ItemCards extends StatelessWidget {
  const ItemCards({super.key, required this.title, this.icon, this.onPressed});

  final Function()? onPressed;
  final String title;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(12),
      ),
      elevation: 5,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: appPadding,
            vertical: appPadding / 2,
          ),
          decoration: BoxDecoration(
            color: secondaryColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.all(appPadding / 2),
                height: 50,
                width: 50,
                child: SvgPicture.asset(icon ?? ''),
              ),
              Text(
                title,
                style: TextStyle(color: textColor, fontSize: 14),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
