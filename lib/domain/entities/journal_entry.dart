class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.userId,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String text;
  final DateTime createdAt;

  String get preview {
    final String firstLine = text.trim().split('\n').first.trim();
    if (firstLine.length <= 80) return firstLine;
    final int cut = firstLine.lastIndexOf(' ', 80);
    return '${firstLine.substring(0, cut > 40 ? cut : 80)}…';
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'text': text,
        'created_at': createdAt.toIso8601String(),
      };

  factory JournalEntry.fromMap(Map<String, Object?> map) => JournalEntry(
        id: map['id']! as String,
        userId: map['user_id']! as String,
        text: map['text']! as String,
        createdAt: DateTime.parse(map['created_at']! as String),
      );
}
