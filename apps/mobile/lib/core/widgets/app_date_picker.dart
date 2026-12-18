import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import 'glass_card.dart';

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

Future<DateTime?> showAppDatePicker(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: AppDatePicker(
          initialDate: initialDate,
          onSelected: (date) => Navigator.of(sheetContext).pop(date),
        ),
      ),
    ),
  );
}

/// App-styled date picker used instead of the platform dialog so the calendar
/// follows the same glass, type, and spacing tokens as the rest of the app.
class AppDatePicker extends StatefulWidget {
  const AppDatePicker({
    super.key,
    required this.initialDate,
    this.onSelected,
  });

  final DateTime initialDate;
  final ValueChanged<DateTime>? onSelected;

  @override
  State<AppDatePicker> createState() => _AppDatePickerState();
}

class _AppDatePickerState extends State<AppDatePicker> {
  late DateTime _selected = DateUtils.dateOnly(widget.initialDate);
  late DateTime _visibleMonth = DateTime(_selected.year, _selected.month);

  void _choose(DateTime date) {
    final value = DateUtils.dateOnly(date);
    setState(() {
      _selected = value;
      _visibleMonth = DateTime(value.year, value.month);
    });
    widget.onSelected?.call(value);
  }

  void _shiftMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final today = DateUtils.dateOnly(DateTime.now());
    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final leading = (first.weekday - DateTime.monday) % 7;
    final dayCount = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );

    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Pilih tanggal',
                style: TextStyle(
                  color: glass.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              Text(
                DateFormat('dd MMM yyyy').format(_selected),
                style: TextStyle(color: glass.accentText, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                tooltip: 'Bulan sebelumnya',
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${_monthNames[_visibleMonth.month - 1]} ${_visibleMonth.year}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: glass.textPrimary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Bulan berikutnya',
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final label in const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'])
                Expanded(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: glass.textMuted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 4.0;
              final width = (constraints.maxWidth - spacing * 6) / 7;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var i = 0; i < leading; i++)
                    SizedBox(width: width, height: 38),
                  for (var day = 1; day <= dayCount; day++)
                    SizedBox(
                      width: width,
                      height: 38,
                      child: _DayCell(
                        date: DateTime(_visibleMonth.year, _visibleMonth.month, day),
                        selected: DateUtils.isSameDay(
                          _selected,
                          DateTime(_visibleMonth.year, _visibleMonth.month, day),
                        ),
                        today: DateUtils.isSameDay(
                          today,
                          DateTime(_visibleMonth.year, _visibleMonth.month, day),
                        ),
                        onTap: _choose,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              _QuickDay(label: 'Kemarin', date: today.subtract(const Duration(days: 1)), onTap: _choose),
              _QuickDay(label: 'Hari ini', date: today, onTap: _choose),
              _QuickDay(label: 'Besok', date: today.add(const Duration(days: 1)), onTap: _choose),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool today;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final foreground = selected ? glass.canvas : glass.textPrimary;

    return InkWell(
      onTap: () => onTap(date),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? glass.accentText : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? glass.accentText
                : today
                    ? glass.accentBorder
                    : Colors.transparent,
          ),
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            color: foreground,
            fontSize: 12.5,
            fontWeight: selected || today ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _QuickDay extends StatelessWidget {
  const _QuickDay({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    return InkWell(
      onTap: () => onTap(date),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: glass.input,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: glass.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: glass.textSecondary,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
