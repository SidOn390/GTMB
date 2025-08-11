import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/features/auth/providers/auth_providers.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';
import 'package:accounting_app/features/dashboard/widgets/change_fy_dialog.dart';
import 'package:go_router/go_router.dart';
import 'package:accounting_app/common/utils/notifications.dart';

/// Reports module home page. Lists available reports and provides
/// navigation or feedback when selected. Detailed report screens
/// would be implemented separately.
class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  void _showNotImplemented(BuildContext context, String title) {
    showErrorFlushbar(context, '$title report not implemented yet');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeFy = ref.watch(financialYearProvider);
    final reports = <String>[
      'General Ledger',
      'Trial Balance',
      'Cash/Bank Book',
      'Day Book',
      'Outstanding Summary',
    ];
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Reports'),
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
        padding: const EdgeInsets.all(16),
        child: ListView.separated(
          itemCount: reports.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final title = reports[index];
            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                title: Text(title),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showNotImplemented(context, title),
              ),
            );
          },
        ),
      ),
    );
  }
}