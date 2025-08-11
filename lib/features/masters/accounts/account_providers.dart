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

/// Model representing an account in the ledger.
class Account {
  final String id;
  String name;
  String city;
  AccountType type;
  bool active;
  Opening opening;
  // NEW: Flag to identify system-generated accounts
  final bool isSystemAccount;

  Account({
    required this.id,
    required this.name,
    required this.city,
    required this.type,
    this.active = true,
    Opening? opening,
    this.isSystemAccount = false,
  }) : opening = opening ?? Opening(amount: 0, isDebit: true);
}

/// StateNotifier that manages a list of accounts.
class AccountsNotifier extends StateNotifier<List<Account>> {
  // FIX: The notifier's initial state is now populated with default accounts.
  AccountsNotifier() : super(_createDefaultAccounts());

  final _uuid = const Uuid();

  /// NEW: A static method to create essential default accounts.
  static List<Account> _createDefaultAccounts() {
    final uuid = const Uuid();
    return [
      Account(
        id: 'cash-default', // Using a fixed ID for easy lookup
        name: 'Cash Account',
        city: 'Default',
        type: AccountType.cash,
        isSystemAccount: true,
      ),
      Account(
        id: 'bank-default', // Using a fixed ID for easy lookup
        name: 'Bank Account',
        city: 'Default',
        type: AccountType.bank,
        isSystemAccount: true,
      ),
    ];
  }

  /// Adds a new account if its name is unique.
  void addAccount({
    required String name,
    required String city,
    required AccountType type,
    required Opening opening,
  }) {
    final exists =
        state.any((acct) => acct.name.toLowerCase() == name.toLowerCase());
    if (exists) {
      throw FormatException('An account with the name "$name" already exists.');
    }
    final account = Account(
      id: _uuid.v4(),
      name: name.trim(),
      city: city.trim(),
      type: type,
      opening: opening,
    );
    state = [...state, account];
  }

  /// Updates an existing account's name and/or type.
  void updateAccount({
    required String id,
    required String name,
    required String city,
    required AccountType type,
    required Opening opening,
  }) {
    final index = state.indexWhere((acct) => acct.id == id);
    if (index == -1) return;

    final accountToUpdate = state[index];
    // System accounts can have their opening balance and city updated, but not name or type.
    if (accountToUpdate.isSystemAccount &&
        (accountToUpdate.name != name.trim() || accountToUpdate.type != type)) {
      throw const FormatException(
          'Cannot change the name or type of a system account.');
    }

    final newName = name.trim();
    // Check for name collision with other accounts
    final collision = state.any((acct) =>
        acct.id != id && acct.name.toLowerCase() == newName.toLowerCase());
    if (collision) {
      throw FormatException(
          'Another account with the name "$newName" already exists.');
    }
    final updated = Account(
      id: id,
      name: newName,
      city: city.trim(),
      type: type,
      active: state[index].active,
      opening: opening,
      isSystemAccount: state[index].isSystemAccount,
    );
    final newState = [...state];
    newState[index] = updated;
    state = newState;
  }

  /// Marks an account as inactive.
  void deactivateAccount(String id) {
    final index = state.indexWhere((acct) => acct.id == id);
    if (index == -1) return;
    final acct = state[index];

    // NEW: Prevent deactivation of system accounts
    if (acct.isSystemAccount) {
      throw const FormatException(
          'Cannot deactivate a required system account.');
    }

    if (!acct.active) return;
    final updated = Account(
        id: acct.id,
        name: acct.name,
        city: acct.city,
        type: acct.type,
        active: false,
        opening: acct.opening,
        isSystemAccount: acct.isSystemAccount);
    final newState = [...state];
    newState[index] = updated;
    state = newState;
  }
}

/// Global provider for the accounts list.
final accountsProvider = StateNotifierProvider<AccountsNotifier, List<Account>>(
  (ref) => AccountsNotifier(),
);
