import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/features/vouchers/voucher_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';

/// Form for creating a bank receipt voucher. The selected bank account
/// will be debited automatically while the counter‑party account will be
/// credited. Bank receipts are used when funds are received into a bank
/// account.
class BankReceiptPage extends ConsumerStatefulWidget {
  const BankReceiptPage({super.key});

  @override
  ConsumerState<BankReceiptPage> createState() => _BankReceiptPageState();
}

class _BankReceiptPageState extends ConsumerState<BankReceiptPage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  String? _selectedBankAccountId;
  String? _selectedPartyAccountId;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _instrumentController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _remarksController.dispose();
    _instrumentController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _saveVoucher() {
    if (!_formKey.currentState!.validate()) return;
    final accounts = ref.read(accountsProvider);
    final bankAccount = accounts.firstWhere(
      (a) => a.id == _selectedBankAccountId && a.active,
      orElse: () => throw FormatException('Select a bank account'),
    );
    final partyAccount = accounts.firstWhere(
      (a) => a.id == _selectedPartyAccountId && a.active,
      orElse: () => throw FormatException('Select a counter‑party account'),
    );
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      showErrorFlushbar(context, 'Enter a valid amount');
      return;
    }
    final lines = [
      // DR Bank
      VoucherLine(accountId: bankAccount.id, isDebit: true, amount: amount),
      // CR Party
      VoucherLine(accountId: partyAccount.id, isDebit: false, amount: amount),
    ];
    try {
      ref.read(vouchersProvider.notifier).addVoucher(
        type: VoucherType.bankReceipt,
        date: _selectedDate,
        lines: lines,
        remarks: _remarksController.text.trim(),
        instrument: _instrumentController.text.trim().isEmpty
            ? null
            : _instrumentController.text.trim(),
      );
      showSuccessFlushbar(context, 'Voucher saved');
      // Reset form fields
      setState(() {
        _selectedBankAccountId = null;
        _selectedPartyAccountId = null;
        _amountController.clear();
        _remarksController.clear();
        _instrumentController.clear();
        _selectedDate = DateTime.now();
      });
    } on FormatException catch (e) {
      showErrorFlushbar(context, e.message);
    } catch (e) {
      showErrorFlushbar(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeFy = ref.watch(financialYearProvider);
    // Filter accounts into bank accounts and non‑bank (counter‑party) accounts.
    final allAccounts = ref.watch(accountsProvider);
    final bankAccounts =
        allAccounts.where((a) => a.active && a.type == AccountType.bank).toList();
    final partyAccounts = allAccounts
        .where((a) => a.active && a.type != AccountType.bank)
        .toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Bank Receipt Voucher'),
        actions: [
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                useRootNavigator: false,
                builder: (ctx) => ChangeFyDialog(),
              );
            },
            child: Chip(
              avatar: const Icon(Icons.calendar_month, size: 18),
              label: Text('FY $activeFy'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(firebaseAuthProvider).signOut();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Enter details for bank receipt. The selected bank account will be debited automatically.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _selectDate(context),
                  child: Text(
                    'Date: ${_selectedDate.toIso8601String().substring(0, 10)}',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedBankAccountId,
                  items: bankAccounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(a.name),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedBankAccountId = val),
                  decoration: const InputDecoration(labelText: 'Bank Account'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Select a bank account';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedPartyAccountId,
                  items: partyAccounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(a.name),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedPartyAccountId = val),
                  decoration: const InputDecoration(labelText: 'From Account'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Select a counter‑party account';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Amount'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Amount is required';
                    }
                    final val = double.tryParse(value);
                    if (val == null || val <= 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _remarksController,
                  decoration: const InputDecoration(labelText: 'Remarks'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _instrumentController,
                  decoration:
                      const InputDecoration(labelText: 'Instrument / Reference'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _saveVoucher,
                  child: const Text('Save Voucher'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}