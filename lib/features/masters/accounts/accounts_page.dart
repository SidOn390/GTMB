import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:accounting_app/common/utils/string_utils.dart';

// Provider to hold the search query state
final accountSearchQueryProvider = StateProvider<String>((ref) => '');

class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFy = ref.watch(financialYearProvider);
    final allAccounts = ref.watch(accountsProvider);
    final searchQuery = ref.watch(accountSearchQueryProvider);

    // Filter accounts based on the search query
    final filteredAccounts = allAccounts.where((acc) {
      final query = searchQuery.toLowerCase();
      return acc.name.toLowerCase().contains(query) ||
          acc.city.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: const Text('Account Master'),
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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: TextField(
                onChanged: (value) =>
                    ref.read(accountSearchQueryProvider.notifier).state = value,
                decoration: const InputDecoration(
                  labelText: 'Search by Name or City',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            // Accounts List
            Expanded(
              child: ListView.builder(
                itemCount: filteredAccounts.length,
                itemBuilder: (context, index) {
                  final account = filteredAccounts[index];
                  final balanceFormatted = NumberFormat.currency(
                          locale: 'en_IN', symbol: '₹ ', decimalDigits: 2)
                      .format(account.opening.amount);
                  return Card(
                    color: account.active
                        ? Theme.of(context).cardColor
                        : Theme.of(context).cardColor.withOpacity(0.5),
                    child: ListTile(
                      title: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(
                              capitalize(account.name),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              capitalize(account.city),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '$balanceFormatted ${account.opening.isDebit ? "Dr" : "Cr"}',
                              textAlign: TextAlign.end,
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: account.opening.isDebit
                                      ? Colors.green[700]
                                      : Colors.red[700]),
                            ),
                          ),
                        ],
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          try {
                            if (value == 'edit') {
                              _showAccountDialog(
                                  context: context, ref: ref, account: account);
                            } else if (value == 'deactivate') {
                              ref
                                  .read(accountsProvider.notifier)
                                  .deactivateAccount(account.id);
                              showSuccessFlushbar(
                                  context, 'Account deactivated');
                            }
                          } on FormatException catch (e) {
                            showErrorFlushbar(context, e.message);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                              value: 'edit', child: Text('Edit')),
                          if (!account.isSystemAccount)
                            PopupMenuItem(
                              value: 'deactivate',
                              enabled: account.active,
                              child: const Text('Deactivate'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAccountDialog(context: context, ref: ref),
        child: const Icon(Icons.add),
      ),
    );
  }
}

Future<void> _showAccountDialog({
  required BuildContext context,
  required WidgetRef ref,
  Account? account,
}) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: false,
    builder: (dialogContext) {
      return _AccountFormDialog(account: account);
    },
  );

  if (result == true && context.mounted) {
    final message = account == null ? 'Account added' : 'Account updated';
    showSuccessFlushbar(context, message);
  }
}

class _AccountFormDialog extends ConsumerStatefulWidget {
  final Account? account;
  const _AccountFormDialog({this.account});
  @override
  ConsumerState<_AccountFormDialog> createState() => _AccountFormDialogState();
}

class _AccountFormDialogState extends ConsumerState<_AccountFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _cityController;
  late TextEditingController _openingController;
  late TextEditingController _debitCreditController;
  late TextEditingController _accountTypeController;

  AccountType? _selectedType;
  bool _isOpeningDebit = true;

  final _nameFocus = FocusNode();
  final _cityFocus = FocusNode();
  final _openingFocus = FocusNode();
  final _debitCreditFocus = FocusNode();

  FocusNode? _autocompleteFocusNodeHolder;

  @override
  void initState() {
    super.initState();
    final acc = widget.account;

    _selectedType = acc?.type;
    _isOpeningDebit = acc?.opening.isDebit ?? true;

    _nameController = TextEditingController(text: acc?.name ?? '');
    _cityController = TextEditingController(text: acc?.city ?? '');
    _openingController =
        TextEditingController(text: acc?.opening.amount.toString() ?? '0');
    _debitCreditController =
        TextEditingController(text: _isOpeningDebit ? 'D' : 'C');
    _accountTypeController = TextEditingController(
        text: _selectedType == null ? '' : capitalize(_selectedType!.name));
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _cityFocus.dispose();
    _openingFocus.dispose();
    _debitCreditFocus.dispose();

    _nameController.dispose();
    _cityController.dispose();
    _openingController.dispose();
    _debitCreditController.dispose();
    _accountTypeController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (_formKey.currentState?.validate() != true) return;

    final notifier = ref.read(accountsProvider.notifier);
    final openingAmount = double.tryParse(_openingController.text) ?? 0.0;
    final opening = Opening(amount: openingAmount, isDebit: _isOpeningDebit);

    // If the type wasn't selected from the dropdown but the text is valid, derive it.
    if (_selectedType == null) {
      final text = _accountTypeController.text.toLowerCase();
      _selectedType =
          AccountType.values.firstWhere((e) => e.name.toLowerCase() == text);
    }

    try {
      if (widget.account == null) {
        notifier.addAccount(
          name: _nameController.text,
          city: _cityController.text,
          type: _selectedType!,
          opening: opening,
        );
      } else {
        notifier.updateAccount(
          id: widget.account!.id,
          name: _nameController.text,
          city: _cityController.text,
          type: _selectedType!,
          opening: opening,
        );
      }
      Navigator.of(context).pop(true);
    } on FormatException catch (e) {
      showErrorFlushbar(context, e.message);
    } catch (e) {
      showErrorFlushbar(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSystem = widget.account?.isSystemAccount ?? false;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 450),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.account == null ? 'Add Account' : 'Edit Account',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _nameController,
                  focusNode: _nameFocus,
                  autofocus: true,
                  readOnly: isSystem,
                  decoration: InputDecoration(
                      labelText: 'Account Name',
                      filled: isSystem,
                      fillColor: Colors.grey[200]),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'Name is required' : null,
                  onFieldSubmitted: (_) => _cityFocus.requestFocus(),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cityController,
                  focusNode: _cityFocus,
                  decoration: const InputDecoration(labelText: 'City'),
                  validator: (v) =>
                      v!.trim().isEmpty ? 'City is required' : null,
                  onFieldSubmitted: (_) => _openingFocus.requestFocus(),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _openingController,
                        focusNode: _openingFocus,
                        decoration:
                            const InputDecoration(labelText: 'Opening Balance'),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*')),
                        ],
                        validator: (v) => double.tryParse(v!) == null
                            ? 'Invalid number'
                            : null,
                        onFieldSubmitted: (_) =>
                            _debitCreditFocus.requestFocus(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 50,
                      child: TextFormField(
                        controller: _debitCreditController,
                        focusNode: _debitCreditFocus,
                        textAlign: TextAlign.center,
                        inputFormatters: [
                          LengthLimitingTextInputFormatter(1),
                          FilteringTextInputFormatter.allow(RegExp(r'[dDcCc]')),
                        ],
                        onChanged: (value) {
                          if (value.isNotEmpty) {
                            setState(() {
                              _isOpeningDebit = value.toLowerCase() == 'd';
                              _debitCreditController.value = TextEditingValue(
                                text: value.toUpperCase(),
                                selection:
                                    const TextSelection.collapsed(offset: 1),
                              );
                            });
                          }
                        },
                        onFieldSubmitted: (_) {
                          _autocompleteFocusNodeHolder?.requestFocus();
                        },
                        validator: (v) => (v == null ||
                                (v.toLowerCase() != 'c' &&
                                    v.toLowerCase() != 'd'))
                            ? 'd/c'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 20.0),
                      child: Text(
                        _isOpeningDebit ? 'Debit' : 'Credit',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 12),
                Autocomplete<AccountType>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return const Iterable<AccountType>.empty();
                    }
                    return AccountType.values.where((AccountType option) {
                      return option.name
                          .toLowerCase()
                          .contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  displayStringForOption: (AccountType option) =>
                      capitalize(option.name),
                  fieldViewBuilder: (BuildContext context,
                      TextEditingController fieldTextEditingController,
                      FocusNode fieldFocusNode,
                      VoidCallback onFieldSubmitted) {
                    _autocompleteFocusNodeHolder = fieldFocusNode;
                    _accountTypeController = fieldTextEditingController;

                    return TextFormField(
                      controller: fieldTextEditingController,
                      focusNode: fieldFocusNode,
                      readOnly: isSystem,
                      decoration: InputDecoration(
                        labelText: 'Account Type',
                        hintText: 'Type to select account type',
                        filled: isSystem,
                        fillColor: Colors.grey[200],
                      ),
                      onFieldSubmitted: (_) => onFieldSubmitted(),
                      validator: (val) {
                        if (val == null || val.isEmpty) {
                          return 'Select a type';
                        }
                        final isValid = AccountType.values.any(
                            (e) => e.name.toLowerCase() == val.toLowerCase());
                        return isValid ? null : 'Invalid type';
                      },
                    );
                  },
                  onSelected: (AccountType selection) {
                    setState(() {
                      _selectedType = selection;
                      _accountTypeController.text = capitalize(selection.name);
                    });
                    _submitForm();
                  },
                  initialValue: TextEditingValue(
                      text: _selectedType == null
                          ? ''
                          : capitalize(_selectedType!.name)),
                  optionsViewBuilder: (BuildContext context,
                      AutocompleteOnSelected<AccountType> onSelected,
                      Iterable<AccountType> options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final AccountType option =
                                  options.elementAt(index);
                              return ListTile(
                                title: Text(capitalize(option.name)),
                                onTap: () => onSelected(option),
                                tileColor:
                                    AutocompleteHighlightedOption.of(context) ==
                                            index
                                        ? Theme.of(context)
                                            .focusColor
                                            .withOpacity(0.1)
                                        : null,
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _submitForm,
                      child: const Text('Save'),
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
