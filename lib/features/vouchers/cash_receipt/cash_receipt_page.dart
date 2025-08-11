import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/features/vouchers/voucher_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';
import 'package:intl/intl.dart';
import 'package:dropdown_search/dropdown_search.dart';

class CashReceiptPage extends ConsumerStatefulWidget {
  const CashReceiptPage({super.key});

  @override
  ConsumerState<CashReceiptPage> createState() => _CashReceiptPageState();
}

class _CashReceiptPageState extends ConsumerState<CashReceiptPage> {
  final _formKey = GlobalKey<FormState>();

  // NEW: State for the date
  DateTime _selectedDate = DateTime.now();

  // NEW: Controllers and FocusNodes for all fields
  late final TextEditingController _dateController;
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _remarksController = TextEditingController();
  final TextEditingController _instrumentController = TextEditingController();

  final _dateFocus = FocusNode();
  final _accountFocus = FocusNode();
  final _amountFocus = FocusNode();
  final _remarksFocus = FocusNode();
  final _instrumentFocus = FocusNode();

  String? _selectedAccountId;

  @override
  void initState() {
    super.initState();
    // NEW: Initialize date controller
    _dateController = TextEditingController(
        text: DateFormat('yyyy-MM-dd').format(_selectedDate));
  }

  @override
  void dispose() {
    _dateController.dispose();
    _amountController.dispose();
    _remarksController.dispose();
    _instrumentController.dispose();
    _dateFocus.dispose();
    _accountFocus.dispose();
    _amountFocus.dispose();
    _remarksFocus.dispose();
    _instrumentFocus.dispose();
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
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _saveVoucher() {
    if (!_formKey.currentState!.validate()) return;

    // Validate and parse the manually entered date
    try {
      _selectedDate = DateFormat('yyyy-MM-dd').parse(_dateController.text);
    } catch (e) {
      showErrorFlushbar(context, 'Invalid date format. Please use YYYY-MM-DD.');
      return;
    }

    final accounts = ref.read(accountsProvider);
    final cashAccount = accounts.firstWhere(
        (a) => a.type == AccountType.cash && a.active,
        orElse: () =>
            throw const FormatException('No active cash account found'));

    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      showErrorFlushbar(context, 'Enter a valid amount');
      return;
    }
    final lines = [
      VoucherLine(accountId: cashAccount.id, isDebit: true, amount: amount),
      VoucherLine(
          accountId: _selectedAccountId!, isDebit: false, amount: amount),
    ];
    try {
      ref.read(vouchersProvider.notifier).addVoucher(
            type: VoucherType.cashReceipt,
            date: _selectedDate,
            lines: lines,
            remarks: _remarksController.text.trim(),
            instrument: _instrumentController.text.trim().isEmpty
                ? null
                : _instrumentController.text.trim(),
          );
      showSuccessFlushbar(context, 'Voucher saved');
      // Clear form
      setState(() {
        _selectedAccountId = null;
        _amountController.clear();
        _remarksController.clear();
        _instrumentController.clear();
        _selectedDate = DateTime.now();
        _dateController.text = DateFormat('yyyy-MM-dd').format(_selectedDate);
      });
      // Reset focus to the date field for the next entry
      FocusScope.of(context).requestFocus(_dateFocus);
    } on FormatException catch (e) {
      showErrorFlushbar(context, e.message);
    } catch (e) {
      showErrorFlushbar(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeFy = ref.watch(financialYearProvider);
    final accounts = ref
        .watch(accountsProvider)
        .where((a) => a.active && a.type != AccountType.cash)
        .toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          // FIX: Robust back navigation
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text('Cash Receipt Voucher'),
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
      // FIX: Center content with a max width for better wide-screen layout
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // FIX: Replaced TextButton with a full TextFormField for date
                    TextFormField(
                      controller: _dateController,
                      focusNode: _dateFocus,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: 'Date',
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.calendar_month),
                          onPressed: () => _selectDate(context),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty)
                          return 'Date is required';
                        try {
                          DateFormat('yyyy-MM-dd').parse(value);
                          return null;
                        } catch (e) {
                          return 'Invalid format (use YYYY-MM-DD)';
                        }
                      },
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_accountFocus),
                    ),
                    const SizedBox(height: 12),
                    // FIX: Replaced Dropdown with a searchable dropdown
                    DropdownSearch<Account>(
                      popupProps: PopupProps.menu(
                        showSearchBox: true,
                        searchFieldProps: TextFieldProps(
                          focusNode: _accountFocus,
                          decoration: const InputDecoration(
                            labelText: 'Search Account',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                        isFilterOnline: false,
                      ),
                      items: accounts,
                      itemAsString: (Account acc) => acc.name,
                      dropdownDecoratorProps: const DropDownDecoratorProps(
                        dropdownSearchDecoration: InputDecoration(
                          labelText: 'From Account',
                        ),
                      ),
                      onChanged: (Account? data) {
                        setState(() => _selectedAccountId = data?.id);
                        // Move focus when an item is selected
                        if (data != null) {
                          FocusScope.of(context).requestFocus(_amountFocus);
                        }
                      },
                      validator: (value) => _selectedAccountId == null
                          ? 'Select an account'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _amountController,
                      focusNode: _amountFocus,
                      // FIX: Restrict input to numbers only
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                            RegExp(r'^\d*\.?\d*')),
                      ],
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Amount'),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Amount is required';
                        final val = double.tryParse(value);
                        if (val == null || val <= 0)
                          return 'Enter a valid amount';
                        return null;
                      },
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_remarksFocus),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _remarksController,
                      focusNode: _remarksFocus,
                      decoration: const InputDecoration(labelText: 'Remarks'),
                      onFieldSubmitted: (_) =>
                          FocusScope.of(context).requestFocus(_instrumentFocus),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _instrumentController,
                      focusNode: _instrumentFocus,
                      decoration: const InputDecoration(
                          labelText: 'Instrument / Reference'),
                      onFieldSubmitted: (_) => _saveVoucher(),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _saveVoucher,
                      child: const Text('Save Voucher'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
