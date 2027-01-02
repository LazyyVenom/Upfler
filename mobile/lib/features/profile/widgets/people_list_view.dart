import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/profile/providers/follow_list_provider.dart';
import 'package:upfler_mobile/features/profile/widgets/follow_list_row.dart';
import 'package:upfler_mobile/features/social/utils/social_actions.dart';
import 'package:upfler_mobile/features/social/widgets/person_row.dart';
import 'package:upfler_mobile/shared/layout/tab_paths.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_empty_state.dart';
import 'package:upfler_mobile/shared/widgets/ui_failure.dart';

class PeopleListView extends ConsumerStatefulWidget {
  const PeopleListView({
    super.key,
    required this.list,
    required this.onLoadMore,
    required this.onRefresh,
    required this.onToggleFollow,
  });

  final AsyncValue<FollowListState> list;
  final Future<void> Function() onLoadMore;
  final Future<void> Function() onRefresh;
  final Future<void> Function(String username) onToggleFollow;

  @override
  ConsumerState<PeopleListView> createState() => _PeopleListViewState();
}

class _PeopleListViewState extends ConsumerState<PeopleListView> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _scroll.position.extentAfter >= 400) return;
    unawaited(_run(widget.onLoadMore));
  }

  Future<void> _run(Future<void> Function() action) =>
      runSocialAction(context, action, failure: 'Failed to load users');

  @override
  Widget build(BuildContext context) {
    final self = ref.watch(currentUsernameProvider);
    return widget.list.when(
      loading: () => const PersonListSkeleton(),
      error: (error, _) => UiFailureInline(
        error: error,
        onRetry: () => unawaited(_run(widget.onRefresh)),
      ),
      data: (state) {
        if (state.items.isEmpty) {
          return const UiEmptyState(
            message: 'No users',
            variant: UiEmptyStateVariant.compact,
          );
        }
        return RefreshIndicator(
          color: context.ui.accent,
          onRefresh: () => _run(widget.onRefresh),
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: UiSpace.s6),
            itemCount: state.items.length + (state.loadingMore ? 1 : 0),
            separatorBuilder: (context, index) => const PersonRowDivider(),
            itemBuilder: (context, index) {
              if (index >= state.items.length) {
                return const PersonRowSkeleton();
              }
              final item = state.items[index];
              return FollowListRow(
                item: item,
                isSelf: item.username == self,
                onOpen: () =>
                    context.push(tabPath(context, 'users/${item.username}')),
                onToggleFollow: () => widget.onToggleFollow(item.username),
              );
            },
          ),
        );
      },
    );
  }
}
