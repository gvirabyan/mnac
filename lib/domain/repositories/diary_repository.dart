import '../entities/diary_entry.dart';

/// Contract for the diary, kept in files on the phone. Implemented in data.
abstract interface class DiaryRepository {
  /// Every soldier's entries, in no particular order.
  List<DiaryEntry> load();

  void save(List<DiaryEntry> entries);

  /// Where the photo called [name] is, whether or not the file exists.
  String photoPath(String name);

  /// Copies a picked photo into the diary and returns its name there.
  Future<String> addPhoto(String sourcePath);

  /// Deletes a photo if it exists.
  void deletePhoto(String name);

  /// Deletes every entry and photo.
  void clear();
}
