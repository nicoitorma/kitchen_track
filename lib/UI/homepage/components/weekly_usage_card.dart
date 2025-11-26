import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class WeeklyUsageCard extends StatelessWidget {
  const WeeklyUsageCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadiusGeometry.circular(12),
      ),
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Weekly usage',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            Gap(10),
            DataTable(
              border: TableBorder.all(),
              headingTextStyle: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
              columns: [
                DataColumn(label: Text('Product Name')),
                DataColumn(label: Text('Usage')),
              ],
              rows: [
                DataRow(
                  cells: [DataCell(Text('Ravioli')), DataCell(Text('3.7 kg'))],
                ),
                DataRow(
                  cells: [DataCell(Text('Lasagna')), DataCell(Text('3 trays'))],
                ),
                DataRow(
                  cells: [
                    DataCell(Text('Arancini')),
                    DataCell(Text('250 pcs')),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
