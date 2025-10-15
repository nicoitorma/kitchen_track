import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class CriticalStockCard extends StatelessWidget {
  const CriticalStockCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 5,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Todo: Critical Stock'))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              border: Border(
                left: BorderSide(color: Colors.red.shade700, width: 5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red,
                    size: 40,
                  ),
                  Gap(20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CRITICAL STOCK LEVEL',
                          style: TextStyle(
                            fontSize: 18,
                            overflow: TextOverflow.visible,
                            fontWeight: FontWeight.bold,
                            color: Colors.red[900],
                          ),
                        ),
                        Text(
                          'x items need immediate reorder',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.red.shade500),
                        ),
                      ],
                    ),
                  ),
                  Gap(20),
                  Icon(Icons.arrow_forward_ios, color: Colors.red.shade700),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
