import 'package:flutter_test/flutter_test.dart';

import 'package:aifit/features/ai_coach/data/models/chat_message.dart';

void main() {
  test('chat_messages satırı ayrıştırılır (rol ve yerel saat)', () {
    final m = ChatMessage.fromJson({
      'id': 'm1',
      'role': 'model',
      'content': '**Merhaba!**',
      'created_at': '2026-11-22T12:00:00Z',
    });
    expect(m.isUser, isFalse);
    expect(m.role, ChatRole.model);
    expect(m.createdAt.isUtc, isFalse);
    expect(m.createdAt.toUtc(), DateTime.utc(2026, 11, 22, 12));

    final u = ChatMessage.fromJson({
      'id': 'm2',
      'role': 'user',
      'content': 'Selam',
      'created_at': '2026-11-22T12:00:01Z',
    });
    expect(u.isUser, isTrue);
  });
}
