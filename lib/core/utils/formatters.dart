/// Israeli date format, e.g. 11.12.2026. (No intl package needed for this.)
String formatDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}.${two(date.month)}.${date.year}';
}

/// Short format for chart labels, e.g. 11.12.
String formatShortDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}.${two(date.month)}';
}

/// Hebrew count: "שאלה אחת" for 1 (passed as [one]), otherwise "6 שאלות".
String countLabel(int count, {required String one, required String many}) =>
    count == 1 ? one : '$count $many';
