import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/pantry_state.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, state, _) {
      final total = state.items.length;
      final expired = state.expiredCount;
      final soon = state.expiringCount;
      final fresh = total - expired - soon;
      final ratio = total == 0 ? 0.0 : fresh / total;
      return Scaffold(
        appBar: AppBar(title: const Text('Food insights')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Your pantry at a glance',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            _InsightTile(
              label: 'Total food items',
              value: '$total',
              icon: Icons.inventory_2_outlined,
            ),
            _InsightTile(
              label: 'Fresh items',
              value: '$fresh',
              icon: Icons.check_circle_outline,
            ),
            _InsightTile(
              label: 'Expiring within 3 days',
              value: '$soon',
              icon: Icons.schedule,
            ),
            _InsightTile(
              label: 'Expired items',
              value: '$expired',
              icon: Icons.warning_amber_outlined,
            ),
            const SizedBox(height: 20),
            const Text(
              'Freshness rate',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: ratio,
              minHeight: 12,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(height: 8),
            Text(
              '${(ratio * 100).round()}% of your current pantry items are not expired or due within three days.',
            ),
            const SizedBox(height: 16),
            const Text(
              'These figures describe current pantry stock. Historical food waste and money saved are not calculated because the app does not yet record disposal history.',
            ),
          ],
        ),
      );
    },
  );
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: const Color(0xFF245C45)),
      title: Text(label),
      trailing: Text(
        value,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
      ),
    ),
  );
}
