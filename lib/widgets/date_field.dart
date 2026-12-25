import 'package:flutter/material.dart';

import '../core/utils/dates.dart';

/// Read-only date selector displaying `DD/MM/YYYY` and opening [showDatePicker].
class DateField extends StatelessWidget {
  const DateField({
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
    this.enabled = true,
    this.label,
    super.key,
  });

  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool enabled;
  final String? label;

  Future<void> _pickDate(BuildContext context) async {
    final DateTime minDay = DateTime(
      firstDate.year,
      firstDate.month,
      firstDate.day,
    );
    final DateTime maxDay = DateTime(
      lastDate.year,
      lastDate.month,
      lastDate.day,
    );
    DateTime initialDay = DateTime(value.year, value.month, value.day);
    if (initialDay.isBefore(minDay)) {
      initialDay = minDay;
    }
    if (initialDay.isAfter(maxDay)) {
      initialDay = maxDay;
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDay,
      firstDate: minDay,
      lastDate: maxDay,
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String formatted = displayDate(isoDate(value));
    return InkWell(
      onTap: enabled ? () => _pickDate(context) : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        isEmpty: false,
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          suffixIcon: Icon(
            Icons.calendar_today,
            size: 18,
            color: enabled ? null : Theme.of(context).disabledColor,
          ),
        ),
        child: Text(
          formatted,
          style: enabled
              ? Theme.of(context).textTheme.bodyMedium
              : Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).disabledColor),
        ),
      ),
    );
  }
}
