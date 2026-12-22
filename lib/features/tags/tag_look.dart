import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';

/// A plane for trips paid in another currency; otherwise a guess from the
/// name, falling back to a suitcase.
IconData tripIcon(TagRow t) {
  if (t.isTravel) return Icons.flight_rounded;
  final s = t.name.toLowerCase();
  bool has(List<String> words) => words.any(s.contains);
  if (has(['wedding', 'diwali', 'party', 'birthday', 'festival'])) {
    return Icons.celebration_rounded;
  }
  if (has(['beach', 'goa', 'island', 'maldives', 'bali'])) {
    return Icons.beach_access_rounded;
  }
  return Icons.luggage_rounded;
}

/// "8 to 13 August", or null when the trip has no dates.
String? tripDates(TagRow t) => t.tripStartDate == null || t.tripEndDate == null
    ? null
    : dateSpan(t.tripStartDate!, t.tripEndDate!);

/// "13 August", "8 to 13 August", "28 August to 3 September", with the year
/// once it isn't this one.
String dateSpan(DateTime a, DateTime b) {
  final now = DateTime.now().year;
  final full = DateFormat(b.year == now ? 'd MMMM' : 'd MMMM y');
  if (DateUtils.isSameDay(a, b)) return full.format(b);
  if (a.year == b.year && a.month == b.month) {
    return '${a.day} to ${full.format(b)}';
  }
  final from = DateFormat(a.year == b.year ? 'd MMMM' : 'd MMMM y');
  return '${from.format(a)} to ${full.format(b)}';
}
