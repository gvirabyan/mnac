import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../domain/entities/diary_entry.dart';
import '../../domain/repositories/diary_repository.dart';
import '../models/diary_entry_model.dart';

/// Keeps the diary in a folder of its own in the documents directory:
/// `entries.json` plus a `photos` folder.
///
/// Not in shared_preferences with the rest: those are rewritten whole on
/// every change of any setting, and a diary grows for the entire service.
///
/// Android's cloud backup skips the photo folder (see `res/xml/backup_rules`
/// and `data_extraction_rules`), so the path must stay in step with those.
class DiaryRepositoryImpl implements DiaryRepository {
  /// [documentsDir] is null only in tests that never set it up; the diary is
  /// then empty.
  DiaryRepositoryImpl(this._documentsDir);

  final String? _documentsDir;

  static const _uuid = Uuid();

  String get _root {
    final dir = _documentsDir;
    if (dir == null) throw StateError('no documents directory');
    return p.join(dir, 'diary');
  }

  File get _entriesFile => File(p.join(_root, 'entries.json'));

  @override
  List<DiaryEntry> load() {
    if (_documentsDir == null) return const [];
    final file = _entriesFile;
    if (!file.existsSync()) return const [];
    try {
      return DiaryEntryModel.listFromJson(
        jsonDecode(file.readAsStringSync()) as List,
      );
    } catch (_) {
      // Moved aside, not left in place: the next save would overwrite it, and
      // with it whatever could still be recovered.
      file.renameSync(
        '${file.path}.damaged-${DateTime.now().millisecondsSinceEpoch}',
      );
      return const [];
    }
  }

  @override
  void save(List<DiaryEntry> entries) {
    final file = _entriesFile;
    file.parent.createSync(recursive: true);
    // Written next to the old file and swapped in, so an app killed halfway
    // leaves the old diary rather than half of the new one.
    File('${file.path}.tmp')
      ..writeAsStringSync(
        jsonEncode(entries.map(DiaryEntryModel.toJson).toList()),
        flush: true,
      )
      ..renameSync(file.path);
  }

  @override
  String photoPath(String name) => p.join(_root, 'photos', name);

  @override
  Future<String> addPhoto(String sourcePath) async {
    final name = '${_uuid.v4()}${p.extension(sourcePath)}';
    final target = File(photoPath(name));
    await target.parent.create(recursive: true);
    await File(sourcePath).copy(target.path);
    return name;
  }

  @override
  void deletePhoto(String name) {
    final file = File(photoPath(name));
    if (file.existsSync()) file.deleteSync();
  }

  @override
  void clear() {
    final dir = Directory(_root);
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }
}
