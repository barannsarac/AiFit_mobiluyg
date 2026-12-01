import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';

final avatarRepositoryProvider = Provider<AvatarRepository>(
  (ref) => AvatarRepository(ref.watch(supabaseClientProvider)),
);

/// Profil fotoğrafı: Supabase Storage "avatars" bucket'ı,
/// yol `{user_id}/avatar.jpg` (RLS: kullanıcı yalnızca kendi klasörü).
class AvatarRepository {
  AvatarRepository(this._client);

  final SupabaseClient _client;

  static const _bucket = 'avatars';

  String _path(String userId) => '$userId/avatar.jpg';

  /// Yükler (varsa üzerine yazar) ve önbellek sorunu olmasın diye
  /// `?v=zaman` eklenmiş public URL'i döndürür.
  Future<String> upload(
    String userId,
    Uint8List bytes, {
    String contentType = 'image/jpeg',
  }) async {
    final bucket = _client.storage.from(_bucket);
    await bucket.uploadBinary(
      _path(userId),
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
    final url = bucket.getPublicUrl(_path(userId));
    return '$url?v=${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> remove(String userId) async {
    await _client.storage.from(_bucket).remove([_path(userId)]);
  }
}
