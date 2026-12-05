/// One note in the diary kept for a soldier: text and photos for a day.
class DiaryEntry {
  const DiaryEntry({
    required this.id,
    required this.soldierId,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.text = '',
    this.photos = const [],
    this.extraPhotosUnlocked = false,
  });

  /// Whether the app shows diary photos. Off for now, while the owner works
  /// out how photo limits should go with Pro; entries keep their photos, and
  /// setting this back to true brings everything back.
  static const bool photosEnabled = false;

  /// Photos every entry can have.
  static const int freePhotos = 1;

  /// Photos added on top of [freePhotos] by watching an ad.
  static const int extraPhotos = 3;

  /// Photos every entry can have with Pro, no ad needed.
  static const int proPhotos = 10;

  final String id;
  final String soldierId;

  /// The day the entry is about, at local midnight.
  final DateTime date;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String text;

  /// File names inside the diary's photo folder, in the order added.
  final List<String> photos;

  /// Whether an ad was watched for this entry's extra photos.
  final bool extraPhotosUnlocked;

  int photoLimit({required bool pro}) => pro
      ? proPhotos
      : freePhotos + (extraPhotosUnlocked ? extraPhotos : 0);

  bool get isEmpty => text.trim().isEmpty && photos.isEmpty;

  DiaryEntry copyWith({
    DateTime? date,
    DateTime? updatedAt,
    String? text,
    List<String>? photos,
    bool? extraPhotosUnlocked,
  }) {
    return DiaryEntry(
      id: id,
      soldierId: soldierId,
      date: date ?? this.date,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      text: text ?? this.text,
      photos: photos ?? this.photos,
      extraPhotosUnlocked: extraPhotosUnlocked ?? this.extraPhotosUnlocked,
    );
  }
}
