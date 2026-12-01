enum ChatRole { user, model }

/// `chat_messages` tablosu satırı.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    required this.createdAt,
    this.isLocal = false,
  });

  final String id;
  final ChatRole role;
  final String content;

  /// Yerel saat.
  final DateTime createdAt;

  /// Sunucuya henüz kaydedilmemiş (iyimser) mesaj.
  final bool isLocal;

  bool get isUser => role == ChatRole.user;

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
    id: json['id'] as String,
    role: json['role'] == 'model' ? ChatRole.model : ChatRole.user,
    content: json['content'] as String,
    createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role.name,
    'content': content,
    'created_at': createdAt.toUtc().toIso8601String(),
  };
}
