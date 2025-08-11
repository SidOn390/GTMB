import 'package:flutter/material.dart';
import 'package:another_flushbar/flushbar.dart';

// Holds a reference to the currently displayed flushbar (if any). This
// allows us to dismiss an existing notification before showing a new
// one, preventing overlay errors like "The specified entry is already
// present in a different Overlay".
Flushbar<dynamic>? _activeFlushbar;

/// Displays a flushbar notification at the top of the screen with an
/// error styling. This can be used throughout the app to show
/// error messages to the user.
/// Shows an error notification using a [Flushbar]. If a previous
/// flushbar is still active, it will be dismissed before showing
/// the new one. This prevents overlay errors and duplicate
/// entries. The returned Future completes after the flushbar is
/// displayed.
Future<void> showErrorFlushbar(BuildContext context, String message) async {
  // Dismiss any existing flushbar before showing a new one. Awaiting
  // the dismissal ensures the underlying OverlayEntry is removed
  // before inserting a new one.
  if (_activeFlushbar != null) {
    try {
      await _activeFlushbar!.dismiss();
    } catch (_) {
      // Ignore errors if the flushbar was already dismissed.
    }
  }
  final flushbar = Flushbar(
    message: message,
    backgroundColor: Colors.redAccent,
    duration: const Duration(seconds: 3),
    flushbarPosition: FlushbarPosition.TOP,
    margin: const EdgeInsets.all(8),
    borderRadius: BorderRadius.circular(8),
  );
  _activeFlushbar = flushbar;
  await flushbar.show(context);
}

/// Displays a flushbar notification with a success styling. Use
/// this for non-error informational messages, such as successful
/// operations.
/// Shows a success notification using a [Flushbar]. If another
/// flushbar is currently visible it will be dismissed first. The
/// returned Future completes after the flushbar is displayed.
Future<void> showSuccessFlushbar(BuildContext context, String message) async {
  if (_activeFlushbar != null) {
    try {
      await _activeFlushbar!.dismiss();
    } catch (_) {
      // ignore
    }
  }
  final flushbar = Flushbar(
    message: message,
    backgroundColor: Colors.green,
    duration: const Duration(seconds: 3),
    flushbarPosition: FlushbarPosition.TOP,
    margin: const EdgeInsets.all(8),
    borderRadius: BorderRadius.circular(8),
  );
  _activeFlushbar = flushbar;
  await flushbar.show(context);
}