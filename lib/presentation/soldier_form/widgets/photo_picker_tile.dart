import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/app_files.dart';
import '../../../core/utils/sized_image.dart';
import '../../../services/image_storage_service.dart';

/// A compact round avatar that picks (and persists) a profile photo: a tap
/// adds or changes it, a small badge marks that, and a second badge removes
/// it when there is one.
class PhotoPickerTile extends ConsumerWidget {
  const PhotoPickerTile({
    super.key,
    required this.photoPath,
    required this.onChanged,
    this.heroTag = 'profile-photo',
  });

  final String? photoPath;
  final ValueChanged<String?> onChanged;
  final String heroTag;

  Future<void> _pick(WidgetRef ref) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    final storage = ref.read(imageStorageServiceProvider);
    final saved = await storage.savePickedImage(picked.path, prefix: 'profile');
    onChanged(saved);
  }

  /// Diameter of the avatar.
  static const double _size = 76;

  /// Diameter of the small badges on its edge.
  static const double _badge = 26;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final hasPhoto = AppFiles.exists(photoPath);

    return SizedBox.square(
      dimension: _size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Semantics(
            button: true,
            label: hasPhoto
                ? AppStrings.onbChangePhoto
                : AppStrings.onbAddPhoto,
            onTap: () => _pick(ref),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => _pick(ref),
              child: Hero(
                tag: heroTag,
                child: CircleAvatar(
                  radius: _size / 2,
                  backgroundColor: scheme.surfaceContainerHighest,
                  // Decoded for the circle, not at the photo's size.
                  backgroundImage: hasPhoto
                      ? coverSized(context, FileImage(File(photoPath!)), _size)
                      : null,
                  child: hasPhoto
                      ? null
                      : Icon(Icons.add_a_photo_outlined, color: scheme.primary),
                ),
              ),
            ),
          ),
          // Add or change: a small accent badge at the bottom right.
          Positioned(
            right: -2,
            bottom: -2,
            child: IgnorePointer(
              child: _Badge(
                size: _badge,
                color: scheme.primary,
                border: scheme.surface,
                child: Icon(
                  hasPhoto ? Icons.edit_rounded : Icons.add_rounded,
                  size: 15,
                  color: scheme.onPrimary,
                ),
              ),
            ),
          ),
          // Remove: a small badge at the top right, only with a photo.
          if (hasPhoto)
            Positioned(
              right: -6,
              top: -6,
              child: Tooltip(
                message: AppStrings.persBackgroundRemove,
                child: Semantics(
                  button: true,
                  label: AppStrings.persBackgroundRemove,
                  onTap: () => onChanged(null),
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => onChanged(null),
                    // A larger invisible tap area around the small badge.
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: _Badge(
                        size: _badge - 4,
                        color: scheme.surfaceContainerHighest,
                        border: scheme.surface,
                        child: Icon(
                          Icons.close_rounded,
                          size: 13,
                          color: scheme.error,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A small round badge with a ring in the page colour, so it reads cut out
/// of the avatar's edge.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.size,
    required this.color,
    required this.border,
    required this.child,
  });

  final double size;
  final Color color;
  final Color border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}
