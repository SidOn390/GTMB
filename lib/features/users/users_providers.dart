import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Enumeration of roles used for role-based access control. These
/// correspond to the specification: EntryOnly, Manager, Admin.
enum Role { entryOnly, manager, admin }

extension RoleName on Role {
  String get name {
    switch (this) {
      case Role.entryOnly:
        return 'EntryOnly';
      case Role.manager:
        return 'Manager';
      case Role.admin:
        return 'Admin';
    }
  }
}

/// A simple user model used in the in-memory users provider. In a
/// production app this data would come from Firebase Auth and
/// Firestore. Each user has a unique ID, an email address, and a
/// role.
class AppUser {
  final String id;
  final String email;
  Role role;
  AppUser({required this.id, required this.email, required this.role});
}

/// A `StateNotifier` that manages a list of users. Provides methods
/// to add a user and update a user’s role. This implementation
/// manages the list in memory only. In a real app, these methods
/// would call Firebase Auth to create accounts and update custom
/// claims or Firestore documents for roles.
class UsersNotifier extends StateNotifier<List<AppUser>> {
  UsersNotifier() : super([]);

  void addUser({required String email, required String password, required Role role}) {
    // For demonstration we do not actually use the password; we only
    // create an in-memory user record. In a real implementation,
    // Firebase Auth would be called here.
    if (state.any((u) => u.email == email)) {
      throw Exception('A user with this email already exists');
    }
    final newUser = AppUser(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      email: email,
      role: role,
    );
    state = [...state, newUser];
  }

  void updateRole(String userId, Role newRole) {
    state = [
      for (final user in state)
        if (user.id == userId)
          AppUser(id: user.id, email: user.email, role: newRole)
        else
          user,
    ];
  }
}

/// The provider that exposes the list of users and the methods to
/// modify it. Widgets can watch this provider to rebuild when the
/// users list changes and call `usersProvider.notifier` to update it.
final usersProvider = StateNotifierProvider<UsersNotifier, List<AppUser>>(
  (ref) => UsersNotifier(),
);