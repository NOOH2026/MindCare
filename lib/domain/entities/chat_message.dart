enum ChatSender { user, assistant }

enum ChatIntent {
  greeting,
  examStress,
  academicPressure,
  sleep,
  anxiety,
  lowMood,
  loneliness,
  motivation,
  gratitude,
  askHelp,
  crisis,
  unknown,
}

enum ChatAction { breathing, article, assessment, bookAppointment, safety }

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.userId,
    required this.sender,
    required this.text,
    required this.createdAt,
    this.intent = ChatIntent.unknown,
    this.actions = const <ChatAction>[],
    this.riskFlagged = false,
  });

  final String id;
  final String userId;
  final ChatSender sender;
  final String text;
  final DateTime createdAt;
  final ChatIntent intent;
  final List<ChatAction> actions;
  final bool riskFlagged;

  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'user_id': userId,
        'sender': sender.name,
        'text': text,
        'created_at': createdAt.toIso8601String(),
        'intent': intent.name,
        'actions': actions.map((ChatAction a) => a.name).join(','),
        'risk_flagged': riskFlagged ? 1 : 0,
      };

  factory ChatMessage.fromMap(Map<String, Object?> map) {
    final String raw = (map['actions'] as String?) ?? '';
    return ChatMessage(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      sender: map['sender'] == 'user' ? ChatSender.user : ChatSender.assistant,
      text: map['text']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
      intent: ChatIntent.values.firstWhere(
        (ChatIntent i) => i.name == map['intent'],
        orElse: () => ChatIntent.unknown,
      ),
      actions: raw.isEmpty
          ? const <ChatAction>[]
          : raw
              .split(',')
              .map((String s) => ChatAction.values.firstWhere(
                    (ChatAction a) => a.name == s,
                    orElse: () => ChatAction.article,
                  ))
              .toList(),
      riskFlagged: (map['risk_flagged'] as int? ?? 0) == 1,
    );
  }
}
