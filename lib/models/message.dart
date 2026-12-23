class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  ChatMessage(this.text, {required this.isUser, DateTime? time})
      : time = time ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'text': text,
        'isUser': isUser,
        'time': time.millisecondsSinceEpoch,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        j['text'],
        isUser: j['isUser'],
        time: DateTime.fromMillisecondsSinceEpoch(j['time']),
      );
}

class ChatSession {
  final String title, agentId;
  final DateTime time;
  final List<ChatMessage> messages;
  ChatSession({
    required this.title,
    required this.agentId,
    required this.messages,
    DateTime? time,
  }) : time = time ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'title': title,
        'agentId': agentId,
        'time': time.millisecondsSinceEpoch,
        'messages': messages.map((m) => m.toJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> j) => ChatSession(
        title: j['title'],
        agentId: j['agentId'],
        time: DateTime.fromMillisecondsSinceEpoch(j['time']),
        messages: (j['messages'] as List)
            .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}
