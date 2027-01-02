import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/analytics/analytics.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/social/data/social_repository.dart';
import 'package:upfler_mobile/features/social/models/post_comment.dart';
import 'package:upfler_mobile/features/social/providers/post_comments_state.dart';
import 'package:upfler_mobile/features/social/providers/social_feed_provider.dart';
import 'package:upfler_mobile/features/social/utils/drafts.dart';
import 'package:upfler_mobile/shared/utils/clock.dart';

const commentsPageSize = 20;

class PostCommentsNotifier extends Notifier<PostCommentsState> {
  PostCommentsNotifier(this.postId);

  final String postId;
  int _requestId = 0;
  Future<void>? _pending;
  final Set<String> _localIds = {};
  final Set<String> _liking = {};

  SocialRepository get _social => ref.read(socialRepositoryProvider);

  @override
  PostCommentsState build() {
    ref.watch(currentUsernameProvider);
    _requestId++;
    _pending = null;
    _localIds.clear();
    _liking.clear();
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(load());
    });
    return const PostCommentsState(loading: true);
  }

  List<PostComment> get _sending => [
    for (final c in state.items)
      if (c.isSending) c,
  ];

  Future<void> load() {
    final pending = _pending;
    if (pending != null) return pending;
    late final Future<void> future;
    future = _load().whenComplete(() {
      if (identical(_pending, future)) _pending = null;
    });
    return _pending = future;
  }

  Future<void> _load() async {
    final id = ++_requestId;
    _localIds.retainAll(_sending.map((c) => c.id));
    state = state.copyWith(loading: true, error: null);
    try {
      final page = await _social.fetchComments(postId, size: commentsPageSize);
      if (!ref.mounted || id != _requestId) return;
      final sending = _sending;
      state = PostCommentsState(
        items: [...page.items, ...sending],
        total: page.total + sending.length,
        loaded: true,
        exhausted: page.items.length < commentsPageSize,
        replyTo: state.replyTo,
        openThreads: state.openThreads,
      );
      _syncCount();
    } catch (error) {
      if (!ref.mounted || id != _requestId) return;
      state = state.copyWith(
        loading: false,
        error: isCancelled(error) ? null : error,
      );
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    final id = _requestId;
    final delivered = state.items.where((c) => !_localIds.contains(c.id));
    final next = delivered.length ~/ commentsPageSize + 1;
    state = state.copyWith(loadingMore: true);
    try {
      final page = await _social.fetchComments(
        postId,
        page: next,
        size: commentsPageSize,
      );
      if (!ref.mounted || id != _requestId) return;
      final fetchedIds = {for (final c in page.items) c.id};
      final loaded = [
        for (final c in state.items)
          if (!_localIds.contains(c.id)) c,
      ];
      final loadedIds = {for (final c in loaded) c.id};
      final fresh = [
        for (final c in page.items)
          if (!loadedIds.contains(c.id)) c,
      ];
      final local = [
        for (final c in state.items)
          if (_localIds.contains(c.id) && !fetchedIds.contains(c.id)) c,
      ];
      _localIds.removeWhere(fetchedIds.contains);
      final items = [...loaded, ...fresh, ...local];
      final exhausted = fresh.isEmpty || page.items.length < commentsPageSize;
      state = state.copyWith(
        items: items,
        total: exhausted ? items.length : page.total + _sending.length,
        exhausted: exhausted,
        loadingMore: false,
      );
      _syncCount();
    } catch (_) {
      if (!ref.mounted || id != _requestId) return;
      state = state.copyWith(loadingMore: false);
      rethrow;
    }
  }

  void replyTo(PostComment? comment) =>
      state = state.copyWith(replyTo: comment);

  void toggleThread(String commentId) {
    final open = {...state.openThreads};
    if (!open.remove(commentId)) open.add(commentId);
    state = state.copyWith(openThreads: open);
  }

  Future<void> add(String content) async {
    final target = state.replyTo;
    final user = ref.read(currentUsernameProvider);
    final analytics = ref.read(analyticsProvider);
    final text = content.trim();
    final draft = PostComment(
      id: newDraftId(),
      postId: postId,
      parentId: target?.parentId ?? target?.id,
      content: text,
      createdAt: ref.read(clockProvider)(),
      author: currentAuthor(ref),
    );
    _localIds.add(draft.id);
    state = state.copyWith(
      items: [...state.items, draft],
      total: state.total + 1,
      replyTo: null,
      openThreads: {...state.openThreads, ?draft.parentId},
    );
    _syncCount();
    try {
      final created = await _social.createComment(
        postId,
        text,
        parentId: target?.id,
      );
      analytics.capture(AnalyticsEvents.commentCreated, {
        AnalyticsProps.mentionCount: created.mentions.length,
        AnalyticsProps.isReply: target != null,
      });
      if (!ref.isCurrentUser(user)) return;
      if (state.items.any((c) => c.id == created.id)) {
        _dropDraft(draft.id);
        return;
      }
      _localIds
        ..remove(draft.id)
        ..add(created.id);
      state = state.copyWith(
        items: [for (final c in state.items) c.id == draft.id ? created : c],
      );
    } catch (_) {
      if (ref.isCurrentUser(user)) {
        _dropDraft(draft.id);
        state = state.copyWith(replyTo: state.replyTo ?? target);
      }
      rethrow;
    }
  }

  void _dropDraft(String id) {
    _localIds.remove(id);
    final items = [
      for (final c in state.items)
        if (c.id != id) c,
    ];
    if (items.length == state.items.length) return;
    state = state.copyWith(items: items, total: state.total - 1);
    _syncCount();
  }

  void _applyLike(String id, {required bool liked, required int likesCount}) {
    state = state.copyWith(
      items: [
        for (final c in state.items)
          c.id == id ? c.copyWith(liked: liked, likesCount: likesCount) : c,
      ],
    );
  }

  Future<void> toggleLike(PostComment comment) async {
    if (!_liking.add(comment.id)) return;
    final user = ref.read(currentUsernameProvider);
    final liked = !comment.liked;
    final guess = comment.likesCount + (liked ? 1 : -1);
    _applyLike(comment.id, liked: liked, likesCount: guess < 0 ? 0 : guess);
    try {
      final saved = await _social.setCommentLike(comment.id, liked: liked);
      if (liked) ref.track(AnalyticsEvents.commentLiked);
      if (!ref.isCurrentUser(user)) return;
      _applyLike(comment.id, liked: saved.liked, likesCount: saved.likesCount);
    } catch (_) {
      if (ref.isCurrentUser(user)) {
        _applyLike(
          comment.id,
          liked: comment.liked,
          likesCount: comment.likesCount,
        );
      }
      rethrow;
    } finally {
      _liking.remove(comment.id);
    }
  }

  Future<void> remove(String commentId) async {
    final before = state.items;
    final kept = [
      for (final c in before)
        if (c.id != commentId && c.parentId != commentId) c,
    ];
    final removed = before.length - kept.length;
    if (removed == 0) return;
    final user = ref.read(currentUsernameProvider);
    final keptIds = {for (final c in kept) c.id};
    state = state.copyWith(
      items: kept,
      total: state.total > removed ? state.total - removed : 0,
      replyTo: keptIds.contains(state.replyTo?.id) ? state.replyTo : null,
    );
    _syncCount();
    try {
      await _social.deleteComment(commentId);
      _localIds.remove(commentId);
    } catch (_) {
      if (ref.isCurrentUser(user) &&
          !state.items.any((c) => c.id == commentId)) {
        final beforeIds = {for (final c in before) c.id};
        final current = {for (final c in state.items) c.id: c};
        state = state.copyWith(
          items: [
            for (final c in before)
              ?(keptIds.contains(c.id) ? current[c.id] : c),
            for (final c in state.items)
              if (!beforeIds.contains(c.id)) c,
          ],
          total: state.total + removed,
        );
        _syncCount();
      }
      rethrow;
    }
  }

  void _syncCount() {
    ref.read(socialFeedProvider.notifier).setCommentsCount(postId, state.total);
  }
}

final postCommentsProvider = NotifierProvider.autoDispose
    .family<PostCommentsNotifier, PostCommentsState, String>(
      PostCommentsNotifier.new,
    );
