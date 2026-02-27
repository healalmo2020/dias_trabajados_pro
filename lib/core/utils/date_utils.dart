String formatShortDate(DateTime d) {
  const months = ['ene','feb','mar','abr','may','jun','jul','ago','sep','oct','nov','dic'];
  final day = d.day.toString().padLeft(2, '0');
  final mon = months[d.month - 1];
  final year = (d.year % 100).toString().padLeft(2, '0');
  return '$day-$mon-$year';
}
// date_utils.dart
class DateUtils {
  // Placeholder for date utility methods
  static String formatDate(DateTime date) {
    return '${date.year}-${date.month}-${date.day}';
  }
}