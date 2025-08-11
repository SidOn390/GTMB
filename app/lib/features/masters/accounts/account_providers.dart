import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Types of accounts supported by the system. Additional types can be
/// added as needed.
enum AccountType { cash, bank, asset, liability, income, expense }

/// Represents the opening balance of an account. The [amount] may be
/// positive or negative depending on the side. A debit opening is
/// represented by a positive amount with [isDebit] = true; a credit
/// opening uses [isDebit] = false.
class Opening {
  double amount;
  bool isDebit;
  Opening({required this.amount, required this.isDebit});
}

/// Model representing an account in the ledger. Accounts are uniquely
/// identified by an `id` and have a `name`, `type` and an
/// `active` flag to indicate whether the account is active. Deactivated
/// accounts remain in the list but should not be selectable for new
/// transactions.
class Account {
  final String id;
  String name;
  AccountType type;
  bool active;
  Opening opening;

  Account({
    required this.id,
    required this.name,
    required this.type,
    this.active = true,
    Opening? opening,
  }) : opening = opening ?? Opening(amount: 0, isDebit: true);
}

/// StateNotifier that manages a list of accounts. It provides methods
/// to add, update and deactivate accounts with validation to ensure
/// uniqueness of account names (case‑insensitive).
class AccountsNotifier extends StateNotifier<List<Account>> {
  AccountsNotifier() : super([]);

  final _uuid = const Uuid();

  /// Adds a new account if its name is unique. Throws a
  /// [FormatException] if the name already exists (case insensitive).
  void addAccount({required String name, required AccountType type}) {
    final exists = state.any((acct) => acct.name.toLowerCase() == name.toLowerCase());
    if (exists) {
      throw FormatException('An account with the name "$name" already exists.');
    }
    final account = Account(
      id: _uuid.v4(),
      name: name.trim(),
      type: type,
      opening: Opening(amount: 0, isDebit: true),
    );
    state = [...state, account];
  }

  /// Updates an existing account's name and/or type. Ensures the new
  /// name (if changed) does not conflict with another account. Throws
  /// [FormatException] on duplicate name.
  void updateAccount({required String id, required String name, required AccountType type}) {
    final index = state.indexWhere((acct) => acct.id == id);
    if (index == -1) return;
    final newName = name.trim();
    // Check for name collision with other accounts
    final collision = state.any((acct) => acct.id != id && acct.name.toLowerCase() == newName.toLowerCase());
    if (collision) {
      throw FormatException('Another account with the name "$newName" already exists.');
    }
    final updated = Account(
      id: id,
      name: newName,
      type: type,
      active: state[index].active,
      opening: state[index].opening,
    );
    final newState = [...state];
    newState[index] = updated;
    state = newState;
  }

  /// Marks an account as inactive. Inactive accounts remain in the list
  /// but should not be selectable for new vouchers. If an account is
  /// already inactive, this has no effect.
  void deactivateAccount(String id) {
    final index = state.indexWhere((acct) => acct.id == id);
    if (index == -1) return;
    final acct = state[index];
    if (!acct.active) return;
    final updated = Account(id: acct.id, name: acct.name, type: acct.type, active: false);
    final newState = [...state];
    newState[index] = updated;
    state = newState;
  }
}

/// Global provider for the accounts list.
final accountsProvider = StateNotifierProvider<AccountsNotifier, List<Account>>(
  (ref) => AccountsNotifier(),
);