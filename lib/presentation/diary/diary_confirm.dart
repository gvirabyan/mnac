import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';

/// Asks before deleting something from the diary.
Future<bool> confirmDiaryDelete(BuildContext context, String title) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(AppStrings.delete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
