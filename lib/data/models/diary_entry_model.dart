import '../../domain/entities/diary_entry.dart';

/// JSON (de)serialization of [DiaryEntry].
abstract final class DiaryEntryModel {
  DiaryEntryModel._();

  static Map<String, dynamic> toJson(DiaryEntry e) => {
        'id': e.id,
        'soldierId': e.soldierId,
        'date': e.date.toIso8601String(),
        'createdAt': e.createdAt.toIso8601String(),
        'updatedAt': e.updatedAt.toIso8601String(),
        'text': e.text,
        'photos': e.photos,
        'extraPhotosUnlocked': e.extraPhotosUnlocked,
      };

  static DiaryEntry fromJson(Map<String, dynamic> json) => DiaryEntry(
        id: json['id'] as String,
        soldierId: json['soldierId'] as String,
        date: DateTime.parse(json['date'] as String),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        text: json['text'] as String? ?? '',
        photos: (json['photos'] as List? ?? const []).cast<String>().toList(),
        extraPhotosUnlocked: json['extraPhotosUnlocked'] as bool? ?? false,
      );

  static List<DiaryEntry> listFromJson(List<dynamic> list) =>
      [for (final e in list) fromJson(e as Map<String, dynamic>)];
}
