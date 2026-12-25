import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Keeps stored paths to files in the app's documents directory valid.
///
/// Photos are saved as absolute paths, but on iOS the documents directory
/// moves to a new container on every app update, so an old path points
/// nowhere while the file itself is still there under the new directory.
abstract final class AppFiles {
  AppFiles._();

  static String? _documentsDir;

  /// The app's documents directory; null before [init].
  static String? get documentsDir => _documentsDir;

  /// Must run before stored settings and soldiers are loaded. Tests pass
  /// [documentsDir] instead of asking the platform.
  static Future<void> init({String? documentsDir}) async {
    _documentsDir =
        documentsDir ?? (await getApplicationDocumentsDirectory()).path;
  }

  static final Set<String> _known = {};

  /// Whether the file at [path] exists, for widgets that check their photo
  /// as they build.
  ///
  /// The disk is asked once per path: a file found is remembered, so a
  /// screen that rebuilds often doesn't touch the disk each time. Stored
  /// photos are never overwritten in place (each gets a new, timestamped
  /// name), so a remembered file stays there until [forget] is called as it
  /// is deleted. A file not found is asked about again next time, as it may
  /// yet appear (a backup being restored, say).
  static bool exists(String? path) {
    if (path == null) return false;
    if (_known.contains(path)) return true;
    final found = File(path).existsSync();
    if (found) _known.add(path);
    return found;
  }

  /// Drops [path] from what [exists] remembers; call when deleting it.
  static void forget(String? path) => _known.remove(path);

  /// Returns [path] re-pointed at the current documents directory when the
  /// file is no longer at [path] but is there under the same name.
  static String? relocate(String? path) {
    final dir = _documentsDir;
    if (path == null || dir == null || File(path).existsSync()) return path;
    final moved = p.join(dir, p.basename(path));
    return File(moved).existsSync() ? moved : path;
  }
}
