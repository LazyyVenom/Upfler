import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/social/models/post_author.dart';
import 'package:upfler_mobile/features/social/models/post_comment.dart';
import 'package:uuid/uuid.dart';

const _draftPrefix = 'draft-';

String newDraftId() => '$_draftPrefix${const Uuid().v4()}';

extension DraftComment on PostComment {
  bool get isSending => id.startsWith(_draftPrefix);
}

PostAuthor currentAuthor(Ref ref) {
  final user = ref.read(currentUserProvider);
  final username = ref.read(currentUsernameProvider) ?? '';
  return PostAuthor(
    username: username,
    name: user == null
        ? username
        : [user.firstName, ?user.lastName].join(' ').trim(),
    avatarUrl: user?.avatarUrl,
    level: 0,
    tierName: '',
  );
}
