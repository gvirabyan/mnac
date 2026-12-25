import 'package:flutter/material.dart';

import '../../core/l10n/app_strings.dart';
import '../../services/app_update_service.dart';
import '../shared/widgets/postcard_dialog.dart';

/// What the user did with the update dialog.
enum UpdateChoice { update, later }

/// Offers [update]. A required one cannot be closed: "Update" takes the user
/// to the store and the dialog stays for when they come back, so the future
/// never completes. An optional one closes with the user's choice; "Update"
/// is left to the caller, so it runs once the dialog is gone.
Future<UpdateChoice> showUpdateDialog(
  BuildContext context, {
  required AppUpdate update,
  required Future<void> Function() onUpdate,
}) async {
  final message =
      update.messages[AppStrings.language.id] ??
      (update.required ? AppStrings.updateRequiredBody : AppStrings.updateBody);

  final choice = await showDialog<UpdateChoice>(
    context: context,
    barrierDismissible: !update.required,
    builder: (context) => PopScope(
      canPop: !update.required,
      child: PostcardDialog(
        icon: Icons.file_upload_outlined,
        title: update.required
            ? AppStrings.updateRequiredTitle
            : AppStrings.updateTitle,
        body: message,
        actions: [
          PostcardAction(
            label: AppStrings.updateNow,
            primary: true,
            onPressed: update.required
                ? onUpdate
                : () => Navigator.of(context).pop(UpdateChoice.update),
          ),
          if (!update.required)
            PostcardAction(
              label: AppStrings.updateLater,
              onPressed: () => Navigator.of(context).pop(UpdateChoice.later),
            ),
        ],
      ),
    ),
  );
  // Closed by tapping outside or "back": the same as "later".
  return choice ?? UpdateChoice.later;
}
