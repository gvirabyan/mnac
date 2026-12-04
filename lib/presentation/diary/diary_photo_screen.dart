import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/l10n/app_strings.dart';
import 'diary_confirm.dart';

/// A diary photo full screen, zoomable. Pops with true when the user asked
/// to delete it.
class DiaryPhotoScreen extends ConsumerWidget {
  const DiaryPhotoScreen({super.key, required this.name});

  final String name;

  Future<void> _delete(BuildContext context) async {
    final confirmed =
        await confirmDiaryDelete(context, AppStrings.diaryPhotoDeleteTitle);
    if (confirmed && context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: AppStrings.delete,
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: InteractiveViewer(
          maxScale: 5,
          child: Image.file(
            File(ref.watch(diaryRepositoryProvider).photoPath(name)),
            errorBuilder: (_, _, _) => const Icon(
              Icons.image_not_supported_outlined,
              color: Colors.white54,
            ),
          ),
        ),
      ),
    );
  }
}
