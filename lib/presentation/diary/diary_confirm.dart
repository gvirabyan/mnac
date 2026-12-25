import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../shared/widgets/postcard_dialog.dart';

/// Asks before deleting something from the diary.
Future<bool> confirmDiaryDelete(BuildContext context, String title) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => PostcardDialog(
      icon: Icons.delete_outline_rounded,
      tone: PostcardTone.danger,
      title: title,
      actions: [
        PostcardAction(
          label: AppStrings.delete,
          primary: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        PostcardAction(
          label: AppStrings.cancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
