/// Brazilian date and duration formats used across the UI.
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

String _twoDigits(int value) => value.toString().padLeft(2, '0');
