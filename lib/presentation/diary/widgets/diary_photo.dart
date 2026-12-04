import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/di/providers.dart';

/// A diary photo filling its space, or a placeholder when the file is gone:
/// a new phone set up from a cloud backup gets the text without the photos.
class DiaryPhoto extends ConsumerWidget {
  const DiaryPhoto({super.key, required this.name, this.cacheWidth = 400});

  final String name;

  /// Width to decode at, in pixels.
  final int cacheWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusSm),
      child: Image.file(
        File(ref.watch(diaryRepositoryProvider).photoPath(name)),
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: Center(
            child: Icon(Icons.image_not_supported_outlined,
                color: scheme.outline),
          ),
        ),
      ),
    );
  }
}
