import 'package:flutter/material.dart';
import 'package:dispensa_livre/app/theme/app_theme.dart';
import 'package:dispensa_livre/core/l10n/generated/app_localizations.dart';

/// How long an undo bar stays on screen (≥ 10 s, constitution III).
const Duration undoSnackBarDuration = Duration(seconds: 10);

/// The app's single "undo" bar. Constitution III requires destructive actions
/// to stay undoable for at least 10 seconds, so every caller gets the same
/// duration, size and wording.
///
/// Grab it with [UndoBar.of] *before* awaiting a database change: the change
/// can rebuild or close the screen that triggered it, and the bar must still
/// show afterwards.
class UndoBar {
  final ScaffoldMessengerState _messenger;
  final String _undoLabel;

  UndoBar._(this._messenger, this._undoLabel);

  static UndoBar of(BuildContext context) =>
      UndoBar._(ScaffoldMessenger.of(context), AppLocalizations.of(context).actionUndo);

  void show({required String message, required VoidCallback onUndo}) {
    _messenger.clearSnackBars();
    _messenger.showSnackBar(
      SnackBar(
        duration: undoSnackBarDuration,
        persist: false,
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: AppTheme.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        action: SnackBarAction(
          label: _undoLabel.toUpperCase(),
          textColor: const Color(0xFFFFD27A),
          onPressed: onUndo,
        ),
      ),
    );
  }
}

/// Convenience for callers that are still mounted when showing the bar.
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  UndoBar.of(context).show(message: message, onUndo: onUndo);
}
