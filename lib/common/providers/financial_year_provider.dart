import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Provider that holds the current financial year as a string
/// in the format `YYYY-YYYY`. The initial value is computed
/// based on the current date in the local time zone (IST). The
/// year starts on 1 April and ends on 31 March.
final financialYearProvider = StateProvider<String>((ref) {
  final now = DateTime.now();
  // Determine the start year of the current FY. If the current month
  // is April (4) or later, the start year is the current year; otherwise
  // it's the previous year.
  final startYear = now.month >= 4 ? now.year : now.year - 1;
  final endYear = startYear + 1;
  return '$startYear-$endYear';
});

/// Provider that returns a list of available financial years for the
/// user to choose from. It generates a range of FY strings around
/// the current FY (two years before and two years after). This can
/// be extended to fetch from Firestore once available.
final availableFinancialYearsProvider = Provider<List<String>>((ref) {
  final currentFy = ref.watch(financialYearProvider);
  final parts = currentFy.split('-');
  int startYear;
  try {
    startYear = int.parse(parts.first);
  } catch (_) {
    final now = DateTime.now();
    startYear = now.month >= 4 ? now.year : now.year - 1;
  }
  // Generate 5 FYs: current -2 through current +2
  return [
    for (int i = -2; i <= 2; i++)
      '${startYear + i}-${startYear + i + 1}'
  ];
});