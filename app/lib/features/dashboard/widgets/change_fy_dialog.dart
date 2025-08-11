import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:accounting_app/common/providers/financial_year_provider.dart';

/// A dialog that allows the user to select a different financial year
/// from a list of available options. Upon saving, the selected FY
/// becomes the active FY via the [financialYearProvider].
class ChangeFyDialog extends ConsumerStatefulWidget {
  const ChangeFyDialog({super.key});

  @override
  ConsumerState<ChangeFyDialog> createState() => _ChangeFyDialogState();
}

class _ChangeFyDialogState extends ConsumerState<ChangeFyDialog> {
  String? _selectedFy;

  @override
  Widget build(BuildContext context) {
    final availableFys = ref.watch(availableFinancialYearsProvider);
    final currentFy = ref.watch(financialYearProvider);
    _selectedFy ??= currentFy;
    return AlertDialog(
      title: const Text('Change Financial Year'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: availableFys.map((fy) {
            return RadioListTile<String>(
              title: Text(fy),
              value: fy,
              groupValue: _selectedFy,
              onChanged: (value) {
                setState(() {
                  _selectedFy = value;
                });
              },
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_selectedFy != null) {
              ref.read(financialYearProvider.notifier).state = _selectedFy!;
            }
            Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}