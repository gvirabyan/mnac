import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/diary_entry.dart';
import '../../domain/repositories/backup_repository.dart';
import '../../domain/repositories/diary_repository.dart';
import '../datasources/local_prefs_data_source.dart';
import '../models/diary_entry_model.dart';

/// Backs up soldiers, settings and the diary into one zip: `backup.json` plus
/// the diary's photos. Also restores the bare JSON file older versions made.
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(this._dataSource, this._diary);

  final LocalPrefsDataSource _dataSource;
  final DiaryRepository _diary;

  static const String _jsonName = 'backup.json';
  static const String _photosDir = 'photos';
  static const int _schemaVersion = 2;

  @override
  Future<String> writeBackupFile() async {
    final entries = _diary.load();
    final soldiersRaw = _dataSource.readSoldiersJson();
    final settingsRaw = _dataSource.readSettingsJson();
    final json = jsonEncode({
      'version': _schemaVersion,
      'soldiers': soldiersRaw == null ? null : jsonDecode(soldiersRaw),
      'activeId': _dataSource.readActiveSoldierId(),
      'settings': settingsRaw == null ? null : jsonDecode(settingsRaw),
      'diary': entries.map(DiaryEntryModel.toJson).toList(),
    });

    // Temporary: the copy that counts is the one the user shares out of here.
    final dir = await getTemporaryDirectory();
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final path = p.join(dir.path, 'mnac_backup_$day.zip');
    final zip = ZipFileEncoder()..create(path);
    zip.addArchiveFile(ArchiveFile.string(_jsonName, json));
    for (final name in entries.expand((e) => e.photos)) {
      final photo = File(_diary.photoPath(name));
      if (!photo.existsSync()) continue;
      // Photos are compressed already; packing them again only takes time.
      await zip.addFile(photo, '$_photosDir/$name', ZipFileEncoder.store);
    }
    await zip.close();
    return path;
  }

  @override
  Future<String?> pickBackupFile() async {
    // Any type: a file saved to a cloud drive often comes back without one.
    final file = await FilePicker.pickFile();
    return file?.path;
  }

  @override
  Future<void> restoreBackupFile(String path) async {
    if (!await _isZip(path)) {
      await _restore(await File(path).readAsString(), const {});
      return;
    }
    final input = InputFileStream(path);
    try {
      final files = {
        for (final f in ZipDecoder().decodeStream(input).files) f.name: f,
      };
      final json = files[_jsonName]?.readBytes();
      if (json == null) throw const FormatException('not a backup');
      await _restore(utf8.decode(json), files);
    } finally {
      await input.close();
    }
  }

  /// Zip files start with "PK".
  Future<bool> _isZip(String path) async {
    final start = await File(path).openRead(0, 2).expand((b) => b).toList();
    return start.length == 2 && start[0] == 0x50 && start[1] == 0x4B;
  }

  /// Adds the backup to what is on the phone rather than replacing it, so
  /// restoring an old one never costs anything written since.
  Future<void> _restore(String json, Map<String, ArchiveFile> files) async {
    final map = jsonDecode(json) as Map<String, dynamic>;
    final soldiers = map['soldiers'] as List?;
    final activeId = map['activeId'];
    final settings = map['settings'];
    // Anything but a backup has neither, and must not pass for an empty one.
    if (soldiers == null && settings == null) {
      throw const FormatException('not a backup');
    }
    final diary = DiaryEntryModel.listFromJson(map['diary'] as List? ?? []);

    // The diary goes first: it is the part that can run out of space, and
    // failing there leaves everything else as it was.
    if (diary.isNotEmpty) {
      final merged = {for (final e in _diary.load()) e.id: e};
      for (final entry in diary) {
        final current = merged[entry.id];
        if (current != null && !entry.updatedAt.isAfter(current.updatedAt)) {
          continue;
        }
        merged[entry.id] = entry;
      }
      _restorePhotos(merged.values, files);
      _diary.save(merged.values.toList());
    }

    if (soldiers != null) {
      final currentRaw = _dataSource.readSoldiersJson();
      final current =
          currentRaw == null ? const [] : jsonDecode(currentRaw) as List;
      final restoredIds = {for (final s in soldiers) (s as Map)['id']};
      await _dataSource.writeSoldiersJson(
        jsonEncode([
          ...soldiers,
          ...current.where((s) => !restoredIds.contains((s as Map)['id'])),
        ]),
      );
    }
    if (activeId is String) {
      await _dataSource.writeActiveSoldierId(activeId);
    }
    if (settings != null) {
      await _dataSource.writeSettingsJson(jsonEncode(settings));
    }
  }

  /// Unpacks the photos [entries] use and the phone does not have.
  void _restorePhotos(
    Iterable<DiaryEntry> entries,
    Map<String, ArchiveFile> files,
  ) {
    for (final name in entries.expand((e) => e.photos)) {
      // Names come from the file being restored: one with a path in it could
      // write outside the photo folder.
      if (name != p.basename(name)) continue;
      final target = File(_diary.photoPath(name));
      if (target.existsSync()) continue;
      final bytes = files['$_photosDir/$name']?.readBytes();
      if (bytes == null) continue;
      target.parent.createSync(recursive: true);
      target.writeAsBytesSync(bytes);
    }
  }
}
