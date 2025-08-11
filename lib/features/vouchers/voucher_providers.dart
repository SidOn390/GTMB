import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Types of vouchers supported by the system. Each voucher type
/// determines the default behaviour of debit and credit accounts.
enum VoucherType {
  cashReceipt,
  cashPayment,
  bankReceipt,
  bankPayment,
  journal,
}

/// A single line in a voucher. It represents either a debit or
/// credit entry for a given account and amount.
class VoucherLine {
  final String accountId;
  final bool isDebit;
  final double amount;
  VoucherLine({
    required this.accountId,
    required this.isDebit,
    required this.amount,
  });
}

/// Model representing a voucher. A voucher may contain multiple
/// lines that must satisfy the double‑entry principle (total debit
/// equals total credit). For simple vouchers like cash receipts,
/// there will be exactly two lines.
class Voucher {
  final String id;
  final VoucherType type;
  final DateTime date;
  final List<VoucherLine> lines;
  final String remarks;
  final String? instrument;

  Voucher({
    required this.id,
    required this.type,
    required this.date,
    required this.lines,
    required this.remarks,
    this.instrument,
  });
}

/// StateNotifier that manages a list of vouchers. Only minimal
/// functionality (adding vouchers) is implemented for now. In later
/// phases this will support editing, deleting and querying by
/// financial year.
class VouchersNotifier extends StateNotifier<List<Voucher>> {
  VouchersNotifier() : super([]);
  final _uuid = const Uuid();
  void addVoucher({
    required VoucherType type,
    required DateTime date,
    required List<VoucherLine> lines,
    required String remarks,
    String? instrument,
  }) {
    // Ensure double-entry: sum of debit amounts must equal sum of credit amounts.
    final totalDebit = lines
        .where((l) => l.isDebit)
        .fold<double>(0, (prev, l) => prev + l.amount);
    final totalCredit = lines
        .where((l) => !l.isDebit)
        .fold<double>(0, (prev, l) => prev + l.amount);
    if (totalDebit != totalCredit) {
      throw FormatException('Total debit (₹$totalDebit) must equal total credit (₹$totalCredit).');
    }
    final voucher = Voucher(
      id: _uuid.v4(),
      type: type,
      date: date,
      lines: lines,
      remarks: remarks,
      instrument: instrument,
    );
    state = [...state, voucher];
  }
}

final vouchersProvider = StateNotifierProvider<VouchersNotifier, List<Voucher>>(
  (ref) => VouchersNotifier(),
);