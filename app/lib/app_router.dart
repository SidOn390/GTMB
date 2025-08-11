
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/dashboard/dashboard_page.dart';
import 'package:accounting_app/features/auth/login/login_page.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/features/masters/accounts/accounts_page.dart';
import 'package:accounting_app/features/vouchers/cash_receipt/cash_receipt_page.dart';
import 'package:accounting_app/features/vouchers/cash_payment/cash_payment_page.dart';
import 'package:accounting_app/features/vouchers/bank_receipt/bank_receipt_page.dart';
import 'package:accounting_app/features/vouchers/bank_payment/bank_payment_page.dart';
import 'package:accounting_app/features/vouchers/journal/journal_page.dart';
import 'package:accounting_app/features/interest/interest_page.dart';
import 'package:accounting_app/features/reports/reports_page.dart';
import 'package:accounting_app/features/users/users_page.dart';

/// A helper class that listens to a stream and notifies its listeners
/// when a new event is emitted. Used to refresh GoRouter when the
/// authentication state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) {
      notifyListeners();
    });
  }
  late final StreamSubscription<dynamic> _subscription;
  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Provides the configured [GoRouter] instance. The router uses
/// Riverpod to watch authentication state and redirects users to
/// appropriate pages based on whether they are logged in.
final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return GoRouter(
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(
      ref.watch(authStateChangesProvider.stream),
    ),
    routes: [
      GoRoute(
        path: '/',
        name: 'dashboard',
        builder: (context, state) => const DashboardPage(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/accounts',
        name: 'accounts',
        builder: (context, state) => const AccountsPage(),
      ),
      GoRoute(
        path: '/vouchers/cash_receipt',
        name: 'cash_receipt',
        builder: (context, state) => const CashReceiptPage(),
      ),
      GoRoute(
        path: '/vouchers/cash_payment',
        name: 'cash_payment',
        builder: (context, state) => const CashPaymentPage(),
      ),
      GoRoute(
        path: '/vouchers/bank_receipt',
        name: 'bank_receipt',
        builder: (context, state) => const BankReceiptPage(),
      ),
      GoRoute(
        path: '/vouchers/bank_payment',
        name: 'bank_payment',
        builder: (context, state) => const BankPaymentPage(),
      ),
      GoRoute(
        path: '/vouchers/journal',
        name: 'journal',
        builder: (context, state) => const JournalPage(),
      ),
      GoRoute(
        path: '/interest',
        name: 'interest',
        builder: (context, state) => const InterestPage(),
      ),
      GoRoute(
        path: '/reports',
        name: 'reports',
        builder: (context, state) => const ReportsPage(),
      ),
      GoRoute(
        path: '/users',
        name: 'users',
        builder: (context, state) => const UsersPage(),
      ),
    ],
    redirect: (context, state) {
      final isLoggedIn = authState.valueOrNull != null;
      // When using newer versions of go_router (v12+), the `subloc` getter
      // has been removed from GoRouterState. Instead, we can inspect the
      // current URI to determine which page is being navigated to. The
      // `uri` property returns the full Uri object of the navigation. We
      // compare its `path` property to identify the login route. If the
      // user is not logged in and is not already headed to `/login`, we
      // redirect them there. Conversely, if the user is logged in and
      // attempts to access the login page, we redirect them to the root.
      // Using `matchedLocation` to determine the current location of the router.
      // `matchedLocation` returns the path portion of the URI matched against
      // the defined routes, without query parameters. This replaces the
      // deprecated `subloc` from earlier versions of go_router. When the
      // user is navigating to the login page, the matchedLocation will be
      // '/login'.
      final loggingIn = state.matchedLocation == '/login';
      if (!isLoggedIn) {
        return loggingIn ? null : '/login';
      }
      if (loggingIn) {
        return '/';
      }
      return null;
    },
  );
});
