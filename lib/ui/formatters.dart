library;

String formatDate(DateTime date) =>
    '${_twoDigits(date.day)}/${_twoDigits(date.month)}/${date.year}';

String formatDateTime(DateTime date) =>
    '${formatDate(date)} às ${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';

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

String _twoDigits(int value) => value.toString().padLeft(2, '0');
