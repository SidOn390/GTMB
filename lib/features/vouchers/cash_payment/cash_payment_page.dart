import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/features/vouchers/voucher_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';
import 'package:go_router/go_router.dart';

/// Form for creating a cash payment voucher. The cash account will be
/// credited automatically while the selected account will be debited.
class CashPaymentPage extends ConsumerStatefulWidget {
  const CashPaymentPage({super.key});
  @override
  ConsumerState<CashPaymentPage> createState() => _CashPaymentPageState();
}

class _CashPaymentPageState extends ConsumerState<CashPaymentPage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  String? _selectedAccountId;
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
    final cashAccount = accounts.firstWhere(
        (a) => a.type == AccountType.cash && a.active,
        orElse: () => throw FormatException('No active cash account found'));
    final selectedAccount = accounts.firstWhere(
        (a) => a.id == _selectedAccountId,
        orElse: () => throw FormatException('Please select an account'));
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      showErrorFlushbar(context, 'Enter a valid amount');
      return;
    }
    final lines = [
      VoucherLine(accountId: selectedAccount.id, isDebit: true, amount: amount),
      VoucherLine(accountId: cashAccount.id, isDebit: false, amount: amount),
    ];
    try {
      ref.read(vouchersProvider.notifier).addVoucher(
        type: VoucherType.cashPayment,
        date: _selectedDate,
        lines: lines,
        remarks: _remarksController.text.trim(),
        instrument: _instrumentController.text.trim().isEmpty
            ? null
            : _instrumentController.text.trim(),
      );
      showSuccessFlushbar(context, 'Voucher saved');
      setState(() {
        _selectedAccountId = null;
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
    final accounts = ref.watch(accountsProvider)
        .where((a) => a.active && a.type != AccountType.cash)
        .toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          // Pop back to the previous route instead of using go('/'), which can
          // trigger navigation assertions when called during build.
          onPressed: () => context.pop(),
        ),
        title: const Text('Cash Payment Voucher'),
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
                  'Enter details for cash payment. The cash account will be credited automatically.',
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
                  value: _selectedAccountId,
                  items: accounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(a.name),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedAccountId = val),
                  decoration: const InputDecoration(labelText: 'To Account'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Select an account';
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
                  decoration: const InputDecoration(labelText: 'Instrument / Reference'),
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