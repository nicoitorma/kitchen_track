import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:kitchen_track/constants/constants.dart';
import 'package:kitchen_track/models/analytic_info_model.dart';

class AnalyticInfoCard extends StatelessWidget {
  const AnalyticInfoCard({super.key, this.onPressed, required this.info});

  final AnalyticInfo info;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      elevation: 3,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: appPadding,
            vertical: appPadding * 0.75,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Count
                  Text(
                    info.count != null ? '${info.count}' : '--',
                    style: TextStyle(
                      color: info.count != null
                          ? (info.color ?? textColor)
                          : Colors.grey[400],
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  // Icon bubble
                  Container(
                    padding: const EdgeInsets.all(8),
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: info.color!.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: SvgPicture.asset(info.svgSrc ?? ''),
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      info.title!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (onPressed != null)
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 10,
                      color: Colors.grey[400],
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
