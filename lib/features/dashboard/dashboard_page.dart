import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/common/utils/notifications.dart';
import 'package:accounting_app/features/dashboard/providers/balance_providers.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:accounting_app/theme/theme.dart';

/// The landing page displayed after successful authentication. In this
/// scaffold phase it serves as a placeholder. Future phases will
/// populate this screen with dashboard tiles and account summaries.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFy = ref.watch(financialYearProvider);
    final cashBalanceAsync = ref.watch(cashBalanceProvider);
    final bankBalanceAsync = ref.watch(bankBalanceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Expanded(
              child: Text('Dashboard'),
            ),
            // FY badge with change button
            GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  useRootNavigator: false,
                  builder: (context) => ChangeFyDialog(),
                );
              },
              child: Chip(
                avatar: const Icon(Icons.calendar_month, size: 18),
                label: Text('FY $activeFy'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(firebaseAuthProvider).signOut();
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Balance cards displayed in a wrap with fixed width to prevent
                // stretching on wide screens. Each card is wrapped in a
                // SizedBox to constrain its width. A Wrap widget handles
                // placement and spacing.
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    SizedBox(
                      width: 320,
                      child: Card(
                        color: AppColors.cardBackground.withOpacity(0.95),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: cashBalanceAsync.when(
                            data: (balance) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Cash Balance',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '₹ ${balance.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            loading: () => const SizedBox(
                              height: 40,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            error: (e, _) => const Text('Error'),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 320,
                      child: Card(
                        color: AppColors.cardBackground.withOpacity(0.95),
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: bankBalanceAsync.when(
                            data: (balance) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bank Balance',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '₹ ${balance.toStringAsFixed(2)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                            loading: () => const SizedBox(
                              height: 40,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            error: (e, _) => const Text('Error'),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Dashboard grid
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      int crossAxisCount;
                      if (constraints.maxWidth < 600) {
                        crossAxisCount = 2;
                      } else if (constraints.maxWidth < 900) {
                        crossAxisCount = 3;
                      } else {
                        crossAxisCount = 4;
                      }
                      return GridView.count(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 5 / 4, // This controls the card shape
                        children: [
                          _DashboardTile(
                            title: 'Account Master',
                            icon: Icons.account_circle,
                            onTap: () =>
                                context.push('/accounts'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Cash Receipt',
                            icon: Icons.attach_money,
                            onTap: () => context.push(
                                '/vouchers/cash_receipt'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Cash Payment',
                            icon: Icons.money_off,
                            onTap: () => context.push(
                                '/vouchers/cash_payment'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Bank Receipt',
                            icon: Icons.account_balance_wallet,
                            onTap: () => context.push(
                                '/vouchers/bank_receipt'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Bank Payment',
                            icon: Icons.payment,
                            onTap: () => context.push(
                                '/vouchers/bank_payment'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Journal Voucher',
                            icon: Icons.receipt_long,
                            onTap: () => context
                                .push('/vouchers/journal'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Interest Calculation',
                            icon: Icons.calculate,
                            onTap: () =>
                                context.push('/interest'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'Reports',
                            icon: Icons.bar_chart,
                            onTap: () =>
                                context.push('/reports'), // Changed to push
                          ),
                          _DashboardTile(
                            title: 'User Management',
                            icon: Icons.supervised_user_circle,
                            onTap: () =>
                                context.push('/users'), // Changed to push
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tile widget used in the dashboard grid. Displays an icon and
/// title and responds to taps by executing [onTap].
class _DashboardTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  const _DashboardTile({
    required this.title,
    required this.icon,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        color: AppColors.cardBackground.withOpacity(0.95),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 1,
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
