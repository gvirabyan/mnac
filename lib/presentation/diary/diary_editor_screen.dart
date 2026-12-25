import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import '../../app/router/app_router.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/di/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/diary_entry.dart';
import '../../domain/entities/soldier_profile.dart';
import '../../services/pro_service.dart';
import '../../services/rewarded_ad_service.dart';
import '../pro/pro_sheet.dart';
import '../shared/state/diary_controller.dart';
import '../shared/widgets/app_date_picker.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/postcard_dialog.dart';
import 'diary_confirm.dart';
import 'diary_photo_screen.dart';
import 'diary_text.dart';
import 'widgets/diary_photo.dart';

/// The ways to add more photos than an entry has for free.
enum _MorePhotos { ad, pro }

/// Writes a new diary entry, or shows and edits [existing].
///
/// There is no save button to forget: the entry is saved on the way out, when
/// the app goes to the background, and whenever its photos change. One left
/// with neither text nor photos is not kept.
class DiaryEditorScreen extends ConsumerStatefulWidget {
  const DiaryEditorScreen({super.key, required this.soldier, this.existing});

  final SoldierProfile soldier;
  final DiaryEntry? existing;

  @override
  ConsumerState<DiaryEditorScreen> createState() => _DiaryEditorScreenState();
}

class _DiaryEditorScreenState extends ConsumerState<DiaryEditorScreen>
    with WidgetsBindingObserver {
  late DiaryEntry _entry = widget.existing ?? _newEntry();
  late final TextEditingController _text = TextEditingController(
    text: _entry.text,
  );

  /// Whether [_entry] has changes, other than its text, not saved yet.
  bool _changed = false;

  /// True while a photo is being picked or an ad is on its way.
  bool _busy = false;
  bool _deleted = false;

  /// Photos an entry can have with an ad watched.
  static const _adPhotos = DiaryEntry.freePhotos + DiaryEntry.extraPhotos;

  int get _photoLimit => _entry.photoLimit(pro: ref.read(proProvider));

  DiaryEntry _newEntry() {
    final now = DateTime.now();
    return DiaryEntry(
      id: const Uuid().v4(),
      soldierId: widget.soldier.id,
      date: AppDateUtils.dateOnly(now),
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _text.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system may end the app from here on without another word.
    if (state != AppLifecycleState.resumed) _save();
  }

  void _save({bool leaving = false}) {
    if (_deleted) return;
    final text = _text.text.trim();
    final next = _entry.copyWith(text: text, updatedAt: DateTime.now());
    final diary = ref.read(diaryControllerProvider.notifier);
    try {
      if (next.isEmpty) {
        // Only once left: an emptied entry may be about to be rewritten.
        if (leaving) diary.delete(next.id);
        return;
      }
      if (!_changed && text == _entry.text) return;
      diary.save(next);
      _entry = next;
      _changed = false;
    } catch (_) {
      _showError();
    }
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppStrings.errorGeneric)));
  }

  void _update(DiaryEntry entry) {
    setState(() {
      _entry = entry;
      _changed = true;
    });
    _save();
  }

  Future<void> _pickDate() async {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _entry.date,
      firstDate: DateTime(2000),
      lastDate: _entry.date.isAfter(today) ? _entry.date : today,
    );
    if (picked != null && mounted) _update(_entry.copyWith(date: picked));
  }

  Future<void> _addPhotos() async {
    if (_busy) return;
    setState(() => _busy = true);
    final repo = ref.read(diaryRepositoryProvider);
    try {
      if (_entry.photos.length >= _photoLimit && !await _raisePhotoLimit()) {
        return;
      }
      final picked = await _pickPhotos(_photoLimit - _entry.photos.length);
      if (picked.isEmpty) return;
      final names = [
        for (final photo in picked) await repo.addPhoto(photo.path),
      ];
      if (!mounted) {
        // Left meanwhile: the entry is already saved without them.
        names.forEach(repo.deletePhoto);
        return;
      }
      _update(_entry.copyWith(photos: [..._entry.photos, ...names]));
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<List<XFile>> _pickPhotos(int room) async {
    const maxSide = 1600.0;
    const quality = 80;
    final picker = ImagePicker();
    // Picking several needs a limit of at least two.
    if (room == 1) {
      final photo = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: maxSide,
        maxHeight: maxSide,
        imageQuality: quality,
        requestFullMetadata: false,
      );
      return [?photo];
    }
    final photos = await picker.pickMultiImage(
      maxWidth: maxSide,
      maxHeight: maxSide,
      imageQuality: quality,
      limit: room,
      requestFullMetadata: false,
    );
    // Some Android pickers ignore the limit.
    return photos.take(room).toList();
  }

  /// Offers more photos for watching an ad or, where it is sold, with Pro.
  /// True when there is room for more.
  Future<bool> _raisePhotoLimit() async {
    if (_entry.extraPhotosUnlocked || _entry.photos.length >= _adPhotos) {
      return await showProSheet(context) && mounted;
    }
    final choice = await showDialog<_MorePhotos>(
      context: context,
      builder: (context) => PostcardDialog(
        icon: Icons.add_photo_alternate_outlined,
        title: AppStrings.diaryMorePhotosTitle,
        body: [
          AppStrings.diaryMorePhotosBody(DiaryEntry.extraPhotos),
          if (proAvailable) AppStrings.diaryMorePhotosPro(DiaryEntry.proPhotos),
        ].join('\n\n'),
        actions: [
          PostcardAction(
            label: AppStrings.diaryWatchAd,
            primary: true,
            onPressed: () => Navigator.of(context).pop(_MorePhotos.ad),
          ),
          if (proAvailable)
            PostcardAction(
              label: AppStrings.proShort,
              onPressed: () => Navigator.of(context).pop(_MorePhotos.pro),
            ),
          PostcardAction(
            label: AppStrings.cancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return false;
    if (choice == _MorePhotos.pro) {
      return await showProSheet(context) && mounted;
    }
    // Someone who left while the ad was loading is not followed by it.
    final result = await ref
        .read(rewardedAdServiceProvider)
        .show(
          stillWanted: () =>
              mounted &&
              WidgetsBinding.instance.lifecycleState ==
                  AppLifecycleState.resumed,
        );
    if (result == RewardedAdResult.dismissed || !mounted) return false;
    _update(_entry.copyWith(extraPhotosUnlocked: true));
    return true;
  }

  Future<void> _openPhoto(String name) async {
    final delete = await Navigator.of(
      context,
    ).push(appPageRoute<bool>(DiaryPhotoScreen(name: name)));
    if (delete != true || !mounted) return;
    _update(
      _entry.copyWith(photos: _entry.photos.where((p) => p != name).toList()),
    );
    ref.read(diaryRepositoryProvider).deletePhoto(name);
  }

  Future<void> _delete() async {
    final confirmed = await confirmDiaryDelete(
      context,
      AppStrings.diaryDeleteTitle,
    );
    if (!confirmed || !mounted) return;
    _deleted = true;
    try {
      ref.read(diaryControllerProvider.notifier).delete(_entry.id);
    } catch (_) {
      _showError();
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final serviceDay = serviceDayText(widget.soldier, _entry.date);
    final maxPhotos = proAvailable ? DiaryEntry.proPhotos : _adPhotos;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save(leaving: true);
      },
      child: GradientScaffold(
        appBar: AppBar(
          title: InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(AppSizes.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          AppDateUtils.formatLong(_entry.date),
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down_rounded),
                    ],
                  ),
                  if (serviceDay != null)
                    Text(serviceDay, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
          actions: [
            if (widget.existing != null)
              IconButton(
                tooltip: AppStrings.delete,
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  autofocus: widget.existing == null,
                  expands: true,
                  maxLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.bodyLarge,
                  decoration: InputDecoration(
                    hintText: AppStrings.diaryTextHint,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.all(
                      AppSizes.screenPadding,
                    ),
                  ),
                ),
              ),
              if (DiaryEntry.photosEnabled)
                SizedBox(
                  height: 96,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(
                      AppSizes.screenPadding,
                      AppSizes.xs,
                      AppSizes.screenPadding,
                      AppSizes.md,
                    ),
                    children: [
                      for (final name in _entry.photos)
                        Padding(
                          padding: const EdgeInsets.only(right: AppSizes.xs),
                          child: GestureDetector(
                            onTap: () => _openPhoto(name),
                            child: SizedBox.square(
                              dimension: 72,
                              child: DiaryPhoto(name: name),
                            ),
                          ),
                        ),
                      if (_entry.photos.length < maxPhotos)
                        _AddPhotoTile(busy: _busy, onTap: _addPhotos),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.busy, required this.onTap});

  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Tooltip(
      message: AppStrings.onbAddPhoto,
      child: Material(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusSm),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: SizedBox.square(
            dimension: 72,
            child: Center(
              child: busy
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(Icons.add_a_photo_outlined, color: accent),
            ),
          ),
        ),
      ),
    );
  }
}
