import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the current Cash balance. This is a stub implementation
/// that returns a fixed value. In later phases this will fetch the
/// live balance from a service or Firestore.
final cashBalanceProvider = FutureProvider<double>((ref) async {
  // TODO: Replace with actual balance calculation from vouchers
  await Future.delayed(const Duration(milliseconds: 100));
  return 100000.0;
});

/// Provides the current Bank balance. This is a stub implementation
/// that returns a fixed value. Replace this with actual logic to
/// compute bank balances from transactions.
final bankBalanceProvider = FutureProvider<double>((ref) async {
  // TODO: Replace with actual balance calculation
  await Future.delayed(const Duration(milliseconds: 100));
  return 50000.0;
});