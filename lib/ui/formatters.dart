library;

String formatDate(DateTime date) =>
    '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';

String formatDateTime(DateTime date) =>
    '${formatDate(date)} às ${formatTime(date)}';

String formatAge(int years) => years == 1 ? '1 ano' : '$years anos';

String formatTime(DateTime date) =>
    '${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

String formatWeekdayShort(DateTime date) =>
    _weekdays[date.weekday - 1].substring(0, 3);

String formatLongDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} de ${_months[date.month - 1]}';

String formatMonth(DateTime date) =>
    '${_months[date.month - 1]} de ${date.year}';

String formatDayMonth(DateTime date) =>
    '${_twoDigits(date.day)}/${_twoDigits(date.month)}';

String formatDuration(Duration duration) {
  if (duration.inSeconds < 1) return '${duration.inMilliseconds} ms';
  if (duration.inMinutes < 1) return '${duration.inSeconds} s';
  return '${duration.inMinutes} min';
}

String formatMonthYear(DateTime date) =>
    '${_twoDigits(date.month)}/${date.year}';

/// Returns the span between the earliest and latest dates (e.g. "03/2024 a
/// 06/2024"), or null when there are no dates.
String? formatPeriod(Iterable<DateTime> dates) {
  if (dates.isEmpty) return null;
  final sorted = dates.toList()..sort();
  final first = formatMonthYear(sorted.first);
  final last = formatMonthYear(sorted.last);
  return first == last ? first : '$first a $last';
}

String formatCount(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';

String capitalize(String text) =>
    text.isEmpty ? text : '${text[0].toUpperCase()}${text.substring(1)}';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

const _weekdays = [
  'segunda-feira',
  'terça-feira',
  'quarta-feira',
  'quinta-feira',
  'sexta-feira',
  'sábado',
  'domingo',
];

const _months = [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
];
