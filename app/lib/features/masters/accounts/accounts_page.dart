import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:accounting_app/features/masters/accounts/account_providers.dart';
import 'package:accounting_app/common/utils/notifications.dart';
import 'package:go_router/go_router.dart';

/// Placeholder page for the Account Master feature.
/// In later phases this will support CRUD operations on
/// chart of accounts with validation and deactivation rules.
class AccountsPage extends ConsumerWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFy = ref.watch(financialYearProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          // Use context.pop() instead of go('/') to avoid navigation
          // assertions when popping from nested routes.
          onPressed: () => context.pop(),
        ),
        title: const Text('Account Master'),
        actions: [
          // FY badge as an action button
          GestureDetector(
            onTap: () {
              showDialog(
                context: context,
                // Use the local navigator so this dialog is inserted into the
                // current overlay instead of the root overlay. This avoids
                // overlay duplication errors.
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
      body: Builder(
        builder: (context) {
          final accounts = ref.watch(accountsProvider);
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: accounts.length + 1,
            itemBuilder: (context, index) {
              // The first item is a header explaining the module.
              if (index == 0) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'Manage your chart of accounts here. You can add, edit or deactivate accounts. '
                    'Inactive accounts cannot be selected in vouchers.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                );
              }
              final account = accounts[index - 1];
              return Card(
                color: account.active
                    ? Theme.of(context).cardColor
                    : Theme.of(context).cardColor.withOpacity(0.5),
                child: ListTile(
                  title: Text(account.name),
                  subtitle: Text(account.type.toString().split('.').last.toUpperCase()),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        _showAccountDialog(context: context, ref: ref, account: account);
                      } else if (value == 'deactivate') {
                        ref.read(accountsProvider.notifier).deactivateAccount(account.id);
                        showSuccessFlushbar(context, 'Account deactivated');
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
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
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _showAccountDialog(context: context, ref: ref);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Displays a dialog for adding or editing an account. When [account]
/// is provided, the dialog operates in edit mode and pre-fills the
/// name and type. Otherwise it creates a new account. If the user
/// submits the form successfully, the changes are applied to
/// [accountsProvider].
void _showAccountDialog({
  required BuildContext context,
  required WidgetRef ref,
  Account? account,
}) {
  showDialog(
    context: context,
    useRootNavigator: false,
    builder: (dialogContext) {
      return _AccountFormDialog(account: account);
    },
  );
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
  AccountType _selectedType = AccountType.asset;
  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.account?.name ?? '');
    _selectedType = widget.account?.type ?? AccountType.asset;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.account == null ? 'Add Account' : 'Edit Account'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Account Name',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<AccountType>(
              value: _selectedType,
              items: AccountType.values
                  .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(type
                            .toString()
                            .split('.')
                            .last
                            .replaceFirst(type.toString().split('.').last[0], type.toString().split('.').last[0].toUpperCase())),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedType = val);
                }
              },
              decoration: const InputDecoration(labelText: 'Account Type'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            final notifier = ref.read(accountsProvider.notifier);
            try {
              if (widget.account == null) {
                notifier.addAccount(
                  name: _nameController.text,
                  type: _selectedType,
                );
                showSuccessFlushbar(context, 'Account added');
              } else {
                notifier.updateAccount(
                  id: widget.account!.id,
                  name: _nameController.text,
                  type: _selectedType,
                );
                showSuccessFlushbar(context, 'Account updated');
              }
              Navigator.of(context).pop();
            } on FormatException catch (e) {
              showErrorFlushbar(context, e.message);
            } catch (e) {
              showErrorFlushbar(context, e.toString());
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}