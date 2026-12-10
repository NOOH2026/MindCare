enum MoodType {
  happy(score: 5),
  calm(score: 4),
  tired(score: 3),
  stressed(score: 2),
  anxious(score: 2),
  sad(score: 1);

  const MoodType({required this.score});

  final int score;

  static MoodType fromName(String value) => MoodType.values.firstWhere(
        (MoodType m) => m.name == value,
        orElse: () => MoodType.calm,
      );
}

class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.userId,
    required this.mood,
    required this.entryDate,
    required this.createdAt,
    this.note,
  });

  final String id;
  final String userId;
  final MoodType mood;

  final DateTime entryDate;
  final DateTime createdAt;
  final String? note;

  MoodEntry copyWith({MoodType? mood, String? note}) => MoodEntry(
        id: id,
        userId: userId,
        mood: mood ?? this.mood,
        entryDate: entryDate,
        createdAt: createdAt,
        note: note ?? this.note,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'mood': mood.name,
        'entry_date': dateKey(entryDate),
        'created_at': createdAt.toIso8601String(),
        'note': note,
      };

  factory MoodEntry.fromMap(Map<String, Object?> map) => MoodEntry(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        mood: MoodType.fromName(map['mood']! as String),
        entryDate: DateTime.parse(map['entry_date']! as String),
        createdAt: DateTime.parse(map['created_at']! as String),
        note: map['note'] as String?,
      );

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
}
