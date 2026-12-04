/// Contract for saving all app data to a single file and reading it back.
/// Implemented in data.
abstract interface class BackupRepository {
  /// Writes a backup file, ready to be shared, and returns its path.
  Future<String> writeBackupFile();

  /// Lets the user pick a backup file and returns its path, or null if they
  /// cancelled.
  Future<String?> pickBackupFile();

  /// Restores the data in the backup at [path]. Throws if it is not one.
  Future<void> restoreBackupFile(String path);
}
