import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/features/vouchers/voucher_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';

/// A voucher page that allows creating journal vouchers with multiple
/// debit and credit lines. The user can add or remove lines, choose
/// accounts and sides, enter amounts, and save when totals balance.
class JournalPage extends ConsumerStatefulWidget {
  const JournalPage({super.key});

  @override
  ConsumerState<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends ConsumerState<JournalPage> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();
  final List<_JournalLine> _lines = [];
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _instrumentController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Start with two empty lines (one debit and one credit) to guide the user.
    _lines.addAll([
      _JournalLine(side: true),
      _JournalLine(side: false),
    ]);
  }

  @override
  void dispose() {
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

  void _addLine() {
    setState(() {
      _lines.add(_JournalLine(side: true));
    });
  }

  void _removeLine(int index) {
    setState(() {
      if (_lines.length > 2) {
        _lines.removeAt(index);
      }
    });
  }

  void _saveVoucher() {
    if (!_formKey.currentState!.validate()) return;
    final accounts = ref.read(accountsProvider);
    final lines = <VoucherLine>[];
    double totalDebit = 0;
    double totalCredit = 0;
    for (final line in _lines) {
      final account = accounts.firstWhere(
        (a) => a.id == line.accountId,
        orElse: () => throw FormatException('Select account for each line'),
      );
      final amount = double.tryParse(line.amountController.text.trim()) ?? 0;
      if (amount <= 0) {
        showErrorFlushbar(context, 'Amounts must be positive');
        return;
      }
      lines.add(
        VoucherLine(accountId: account.id, isDebit: line.side, amount: amount),
      );
      if (line.side) {
        totalDebit += amount;
      } else {
        totalCredit += amount;
      }
    }
    if (totalDebit != totalCredit) {
      showErrorFlushbar(
        context,
        'Total debit (₹${totalDebit.toStringAsFixed(2)}) must equal total credit (₹${totalCredit.toStringAsFixed(2)}).',
      );
      return;
    }
    try {
      ref.read(vouchersProvider.notifier).addVoucher(
        type: VoucherType.journal,
        date: _selectedDate,
        lines: lines,
        remarks: _remarksController.text.trim(),
        instrument: _instrumentController.text.trim().isEmpty
            ? null
            : _instrumentController.text.trim(),
      );
      showSuccessFlushbar(context, 'Journal voucher saved');
      // Reset: keep two empty lines
      setState(() {
        _lines.clear();
        _lines.addAll([
          _JournalLine(side: true),
          _JournalLine(side: false),
        ]);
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
    final accounts = ref.watch(accountsProvider).where((a) => a.active).toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Journal Voucher'),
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
                  'Enter details for journal voucher. Add debit and credit lines, ensuring totals balance.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => _selectDate(context),
                  child: Text(
                    'Date: ${_selectedDate.toIso8601String().substring(0, 10)}',
                  ),
                ),
                const SizedBox(height: 12),
                // Lines list
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _lines.length,
                  itemBuilder: (context, index) {
                    final line = _lines[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            flex: 4,
                            child: DropdownButtonFormField<String>(
                              // Assign a unique key per index to avoid GlobalKey reuse in
                              // the list of form fields. Without a key, Flutter may
                              // recycle internal keys leading to assertion errors.
                              key: ValueKey('account-\$index'),
                              value: line.accountId,
                              items: accounts
                                  .map((a) => DropdownMenuItem(
                                        value: a.id,
                                        child: Text(a.name),
                                      ))
                                  .toList(),
                              onChanged: (val) {
                                setState(() => line.accountId = val);
                              },
                              decoration: const InputDecoration(
                                labelText: 'Account',
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Select account';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<bool>(
                              key: ValueKey('side-\$index'),
                              value: line.side,
                              items: const [
                                DropdownMenuItem(
                                  value: true,
                                  child: Text('Debit'),
                                ),
                                DropdownMenuItem(
                                  value: false,
                                  child: Text('Credit'),
                                ),
                              ],
                              onChanged: (val) {
                                setState(() => line.side = val ?? true);
                              },
                              decoration: const InputDecoration(
                                labelText: 'Side',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              key: ValueKey('amount-\$index'),
                              controller: line.amountController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Amount',
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Amount';
                                }
                                final val = double.tryParse(value);
                                if (val == null || val <= 0) {
                                  return 'Invalid';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (_lines.length > 2)
                            IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _removeLine(index),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                TextButton.icon(
                  onPressed: _addLine,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Line'),
                ),
                const SizedBox(height: 12),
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

/// Helper class representing a single journal voucher line. This is not
/// persisted directly but used in the UI for data entry.
class _JournalLine {
  String? accountId;
  bool side; // true = debit, false = credit
  final TextEditingController amountController;
  _JournalLine({required this.side}) : amountController = TextEditingController();
}