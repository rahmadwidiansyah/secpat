import 'package:intl/intl.dart';

const _englishMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _indonesianMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Formats a date with Indonesian month abbreviations without requiring the
/// async `initializeDateFormatting` bootstrap.
String formatIndonesianDate(
  DateTime date, {
  String pattern = 'dd MMM yyyy',
}) {
  var formatted = DateFormat(pattern).format(date);
  for (var i = 0; i < _englishMonths.length; i++) {
    formatted = formatted.replaceAll(_englishMonths[i], _indonesianMonths[i]);
  }
  return formatted;
}
