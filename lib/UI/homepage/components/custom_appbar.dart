import 'package:flutter/material.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/constants/responsive.dart';

class CustomAppbar extends StatelessWidget {
  const CustomAppbar({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (!Responsive.isDesktop(context))
          IconButton(
            onPressed: Scaffold.hasDrawer(context)
                ? () {
                    Scaffold.of(context).openDrawer();
                  }
                : null,
            icon: Icon(Icons.menu, color: textColor.withValues(alpha: 0.5)),
          ),
        // if (ModalRoute.of(context)!.settings.name == '/scheduled')
        //   Expanded(child: SearchField())
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.end,
        //   children: [ProfileInfo()],
        // ),
      ],
    );
  }
}
