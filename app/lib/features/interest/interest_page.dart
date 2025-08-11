import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:intl/intl.dart';
import 'package:accounting_app/common/utils/notifications.dart';

/// A simple interest calculation page. Users select an account,
/// start and end dates, and an annual rate %. The module calculates
/// interest on the account's opening balance for the period and
/// displays a summary table. This is a simplified implementation
/// suitable for demonstration; in a full app, you would compute
/// interest on running balances.
class InterestPage extends ConsumerStatefulWidget {
  const InterestPage({super.key});

  @override
  ConsumerState<InterestPage> createState() => _InterestPageState();
}

class _InterestPageState extends ConsumerState<InterestPage> {
  final _formKey = GlobalKey<FormState>();
  String? _selectedAccountId;
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  final TextEditingController _rateController = TextEditingController();
  List<_InterestRow> _results = [];

  @override
  void dispose() {
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context, bool isStart) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _endDate = picked;
          }
        } else {
          _endDate = picked;
          if (_endDate.isBefore(_startDate)) {
            _startDate = picked;
          }
        }
      });
    }
  }

  void _calculateInterest() {
    if (!_formKey.currentState!.validate()) return;
    final accounts = ref.read(accountsProvider);
    final account = accounts.firstWhere(
      (a) => a.id == _selectedAccountId && a.active,
      orElse: () => throw FormatException('Select an account'),
    );
    // Determine principal: use opening balance amount (absolute value). For
    // demonstration we ignore side; negative means payable (interest expense).
    final principal = account.opening.amount.abs();
    final rate = double.parse(_rateController.text.trim());
    final days = _endDate.difference(_startDate).inDays + 1;
    final interest = principal * rate * days / (365 * 100);
    setState(() {
      _results = [
        _InterestRow(
          start: _startDate,
          end: _endDate,
          days: days,
          principal: principal,
          rate: rate,
          interest: interest,
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final activeFy = ref.watch(financialYearProvider);
    final accounts = ref.watch(accountsProvider)
        .where((a) => a.active && a.type != AccountType.cash && a.type != AccountType.bank)
        .toList();
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Interest Calculation'),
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
                  'Calculate simple interest on running balance. Select an account, date range and annual rate.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedAccountId,
                  items: accounts
                      .map((a) => DropdownMenuItem(
                            value: a.id,
                            child: Text(a.name),
                          ))
                      .toList(),
                  onChanged: (val) => setState(() => _selectedAccountId = val),
                  decoration: const InputDecoration(labelText: 'Account'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Select account';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => _pickDate(context, true),
                        child: Text('Start: ${DateFormat('yyyy-MM-dd').format(_startDate)}'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton(
                        onPressed: () => _pickDate(context, false),
                        child: Text('End: ${DateFormat('yyyy-MM-dd').format(_endDate)}'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _rateController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Annual Rate (%)'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Rate is required';
                    }
                    final val = double.tryParse(value);
                    if (val == null || val <= 0) {
                      return 'Enter a valid rate';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _calculateInterest,
                  child: const Text('Calculate'),
                ),
                const SizedBox(height: 16),
                if (_results.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Results:',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      DataTable(
                        columns: const [
                          DataColumn(label: Text('Start')),
                          DataColumn(label: Text('End')),
                          DataColumn(label: Text('Days')),
                          DataColumn(label: Text('Principal')),
                          DataColumn(label: Text('Rate %')),
                          DataColumn(label: Text('Interest')),
                        ],
                        rows: _results
                            .map((r) => DataRow(cells: [
                                  DataCell(Text(DateFormat('yyyy-MM-dd').format(r.start))),
                                  DataCell(Text(DateFormat('yyyy-MM-dd').format(r.end))),
                                  DataCell(Text(r.days.toString())),
                                  DataCell(Text('₹ ${r.principal.toStringAsFixed(2)}')),
                                  DataCell(Text(r.rate.toStringAsFixed(2))),
                                  DataCell(Text('₹ ${r.interest.toStringAsFixed(2)}')),
                                ]))
                            .toList(),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InterestRow {
  final DateTime start;
  final DateTime end;
  final int days;
  final double principal;
  final double rate;
  final double interest;
  _InterestRow({
    required this.start,
    required this.end,
    required this.days,
    required this.principal,
    required this.rate,
    required this.interest,
  });
}