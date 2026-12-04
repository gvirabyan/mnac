import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/diary_entry.dart';
import 'soldiers_controller.dart';

/// Every soldier's diary entries. Screens read [diaryEntriesProvider].
///
/// The state changes before the write, so an entry that could not be written
/// (a full disk) is still there to read and copy while the app is open.
class DiaryController extends Notifier<List<DiaryEntry>> {
  @override
  List<DiaryEntry> build() => ref.watch(diaryRepositoryProvider).load();

  /// Adds [entry], or replaces the one with its id.
  void save(DiaryEntry entry) => _persist([
        ...state.where((e) => e.id != entry.id),
        entry,
      ]);

  /// Deletes an entry with its photos.
  void delete(String id) => _deleteWhere((e) => e.id == id);

  /// Deletes a soldier's whole diary.
  void deleteForSoldier(String soldierId) =>
      _deleteWhere((e) => e.soldierId == soldierId);

  /// Re-reads from storage (used after a restore).
  void reload() => state = ref.read(diaryRepositoryProvider).load();

  /// Removes everything (used by the app reset flow).
  void clearAll() {
    state = const [];
    ref.read(diaryRepositoryProvider).clear();
  }

  void _deleteWhere(bool Function(DiaryEntry) test) {
    final gone = state.where(test).toList();
    if (gone.isEmpty) return;
    _persist(state.where((e) => !test(e)).toList());
    final repo = ref.read(diaryRepositoryProvider);
    gone.expand((e) => e.photos).forEach(repo.deletePhoto);
  }

  void _persist(List<DiaryEntry> next) {
    state = next;
    ref.read(diaryRepositoryProvider).save(next);
  }
}

final diaryControllerProvider =
    NotifierProvider<DiaryController, List<DiaryEntry>>(DiaryController.new);

/// The active soldier's entries, newest day first.
final diaryEntriesProvider = Provider<List<DiaryEntry>>((ref) {
  final soldierId = ref.watch(activeSoldierProvider.select((s) => s?.id));
  return ref
      .watch(diaryControllerProvider)
      .where((e) => e.soldierId == soldierId)
      .toList()
    ..sort((a, b) {
      final byDay = b.date.compareTo(a.date);
      return byDay != 0 ? byDay : b.createdAt.compareTo(a.createdAt);
    });
});

/// Days the active soldier's diary has something for, at midnight.
final diaryDaysProvider = Provider<Set<DateTime>>(
  (ref) => {
    for (final e in ref.watch(diaryEntriesProvider))
      AppDateUtils.dateOnly(e.date),
  },
);
