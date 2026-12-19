import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/pantry_state.dart';

class ExpiryCalendarScreen extends StatefulWidget {
  const ExpiryCalendarScreen({super.key});

  @override
  State<ExpiryCalendarScreen> createState() => _ExpiryCalendarScreenState();
}

class _ExpiryCalendarScreenState extends State<ExpiryCalendarScreen> {
  DateTime _selectedDate = _dateOnly(DateTime.now());

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  @override
  Widget build(BuildContext context) => Consumer<PantryState>(
    builder: (context, state, _) {
      final selectedItems = state.items
          .where((item) => _dateOnly(item.expiryDate) == _selectedDate)
          .toList();
      selectedItems.sort((a, b) => a.name.compareTo(b.name));

      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Expiry calendar',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const Text('Choose a date to see which food expires.'),
          const SizedBox(height: 16),
          Card(
            child: CalendarDatePicker(
              initialDate: _selectedDate,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
              onDateChanged: (date) =>
                  setState(() => _selectedDate = _dateOnly(date)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Expires on ${_selectedDate.day.toString().padLeft(2, '0')}/'
            '${_selectedDate.month.toString().padLeft(2, '0')}/'
            '${_selectedDate.year}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (selectedItems.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text('No pantry items have this expiry date.'),
              ),
            )
          else
            ...selectedItems.map((item) {
              final expired = item.isExpired;
              final soon = item.isExpiringSoon;
              final colour = expired
                  ? Colors.red
                  : soon
                  ? Colors.orange
                  : Colors.green;
              final status = expired
                  ? 'Expired'
                  : soon
                  ? 'Use soon'
                  : 'Fresh';
              final qty = item.quantity.toStringAsFixed(
                item.quantity % 1 == 0 ? 0 : 1,
              );
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: colour.withValues(alpha: 0.12),
                    child: Icon(Icons.event, color: colour),
                  ),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('$qty ${item.unit} · ${item.location}'),
                  trailing: Text(
                    status,
                    style: TextStyle(
                      color: colour,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            }),
        ],
      );
    },
  );
}
