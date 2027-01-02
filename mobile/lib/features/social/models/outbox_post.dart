import 'package:flutter/foundation.dart';
import 'package:upfler_mobile/features/social/models/create_post_request.dart';
import 'package:upfler_mobile/features/social/models/feed_post.dart';

@immutable
class OutboxPost {
  const OutboxPost({
    required this.post,
    required this.request,
    required this.todayCount,
    this.failed = false,
  });

  final FeedPost post;
  final CreatePostRequest request;
  final int todayCount;
  final bool failed;

  String get id => post.id;

  OutboxPost withFailed(bool failed) => OutboxPost(
    post: post,
    request: request,
    todayCount: todayCount,
    failed: failed,
  );
}
