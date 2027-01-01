import 'package:flutter/foundation.dart';
import 'package:upfler_mobile/features/social/models/post_comment.dart';

const _unset = Object();

@immutable
class PostCommentsState {
  const PostCommentsState({
    this.items = const [],
    this.total = 0,
    this.loaded = false,
    this.exhausted = false,
    this.loading = false,
    this.loadingMore = false,
    this.error,
    this.replyTo,
    this.openThreads = const {},
  });

  final List<PostComment> items;
  final int total;
  final bool loaded;
  final bool exhausted;
  final bool loading;
  final bool loadingMore;
  final Object? error;
  final PostComment? replyTo;
  final Set<String> openThreads;

  bool get hasMore => loaded && !exhausted && items.length < total;

  List<PostComment> get roots {
    final ids = {for (final c in items) c.id};
    return [
      for (final c in items)
        if (!ids.contains(c.parentId)) c,
    ];
  }

  List<PostComment> repliesTo(String commentId) => [
    for (final c in items)
      if (c.parentId == commentId) c,
  ];

  PostCommentsState copyWith({
    List<PostComment>? items,
    int? total,
    bool? loaded,
    bool? exhausted,
    bool? loading,
    bool? loadingMore,
    Object? error = _unset,
    Object? replyTo = _unset,
    Set<String>? openThreads,
  }) {
    return PostCommentsState(
      items: items ?? this.items,
      total: total ?? this.total,
      loaded: loaded ?? this.loaded,
      exhausted: exhausted ?? this.exhausted,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: identical(error, _unset) ? this.error : error,
      replyTo: identical(replyTo, _unset)
          ? this.replyTo
          : replyTo as PostComment?,
      openThreads: openThreads ?? this.openThreads,
    );
  }
}
