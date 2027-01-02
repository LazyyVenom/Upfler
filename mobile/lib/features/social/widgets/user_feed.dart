import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/shared/widgets/ui_failure.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';
import 'package:upfler_mobile/features/habits/providers/my_habits_provider.dart';
import 'package:upfler_mobile/features/habits/providers/suggested_habits_provider.dart';
import 'package:upfler_mobile/features/habits/widgets/suggested_habit_list.dart';
import 'package:upfler_mobile/features/social/models/feed_filter.dart';
import 'package:upfler_mobile/features/social/providers/social_feed_provider.dart';
import 'package:upfler_mobile/features/social/widgets/create_post_sheet.dart';
import 'package:upfler_mobile/features/social/widgets/feed_post_card.dart';
import 'package:upfler_mobile/features/social/widgets/outbox_post_card.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_empty_state.dart';
import 'package:upfler_mobile/shared/widgets/ui_tabs.dart';
import 'package:upfler_mobile/shared/widgets/ui_skeletons.dart';
import 'package:upfler_mobile/shared/widgets/ui_swipe_tabs.dart';

const _suggestedCount = 3;
const _suggestionsAfterPost = 3;

class UserFeedSlivers extends ConsumerStatefulWidget {
  const UserFeedSlivers({super.key, this.drag});

  final ValueListenable<double>? drag;

  @override
  ConsumerState<UserFeedSlivers> createState() => _UserFeedSliversState();
}

class _UserFeedSliversState extends ConsumerState<UserFeedSlivers> {
  @override
  void initState() {
    super.initState();
    _fetchAfterFrame();
  }

  void _fetchAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(socialFeedProvider.notifier).fetchFeed();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentUsernameProvider, (previous, next) {
      if (next != null && next != previous) _fetchAfterFrame();
    });
    final state = ref.watch(
      socialFeedProvider.select(
        (s) => (
          posts: s.posts,
          outbox: s.outbox,
          total: s.total,
          loading: s.loading,
          error: s.error,
          filter: s.filter,
        ),
      ),
    );
    final notifier = ref.read(socialFeedProvider.notifier);
    final posts = state.posts;
    final hasHabits = ref.watch(
      myHabitsProvider.select((s) => s.value?.isNotEmpty ?? false),
    );
    final suggested =
        hasHabits &&
            (state.filter == FeedFilter.all ||
                state.filter == FeedFilter.interests)
        ? ref.watch(suggestedHabitsProvider).value ?? const <HabitTemplate>[]
        : const <HabitTemplate>[];
    final suggestionsIndex = math.min(_suggestionsAfterPost, posts.length) - 1;
    final hasMore = posts.length < state.total;
    final isEmpty = posts.isEmpty && state.outbox.isEmpty;

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: UiTabs(
            variant: UiTabsVariant.underline,
            tabs: const [
              UiTab(label: 'All'),
              UiTab(label: 'Interests'),
              UiTab(label: 'Following'),
              UiTab(label: 'Mine'),
            ],
            selectedIndex: FeedFilter.values.indexOf(state.filter),
            drag: widget.drag,
            onChanged: (index) => notifier.setFilter(FeedFilter.values[index]),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: UiSpace.s4)),
        if (state.outbox.isNotEmpty)
          SliverList.list(
            children: [
              for (final entry in state.outbox)
                Padding(
                  key: ValueKey(entry.id),
                  padding: const EdgeInsets.only(bottom: UiSpace.s4),
                  child: OutboxPostCard(entry: entry),
                ),
            ],
          ),
        if (state.loading && posts.isEmpty)
          const SliverToBoxAdapter(
            child: UiSwipeSlide(
              child: Column(
                children: [
                  UiSkeletonPost(),
                  UiSkeletonPost(),
                  UiSkeletonPost(),
                ],
              ),
            ),
          )
        else if (state.error != null && posts.isEmpty)
          SliverToBoxAdapter(
            child: UiSwipeSlide(
              child: UiFailureInline(
                error: state.error,
                onRetry: () => notifier.fetchFeed(),
              ),
            ),
          )
        else if (posts.isNotEmpty)
          SliverList.separated(
            itemCount: posts.length + (hasMore && state.loading ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: UiSpace.s4),
            itemBuilder: (context, index) {
              if (index >= posts.length) {
                return const UiSkeletonPost();
              }
              final post = posts[index];
              return UiSwipeSlide(
                key: ValueKey(post.id),
                child: suggested.isNotEmpty && index == suggestionsIndex
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: UiSpace.s4,
                        children: [
                          FeedPostCard(post: post),
                          _SuggestedHabits(
                            habits: suggested.take(_suggestedCount).toList(),
                          ),
                        ],
                      )
                    : FeedPostCard(post: post),
              );
            },
          )
        else if (isEmpty)
          const SliverToBoxAdapter(child: UiSwipeSlide(child: _EmptyFeed())),
        const SliverToBoxAdapter(child: SizedBox(height: UiSpace.s6)),
      ],
    );
  }
}

class _SuggestedHabits extends StatelessWidget {
  const _SuggestedHabits({required this.habits});

  final List<HabitTemplate> habits;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s2,
      children: [
        const SuggestedHabitsHeader(title: 'Try something new'),
        SuggestedHabitTiles(habits: habits, source: HabitAdoptSources.feed),
      ],
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    return UiEmptyState(
      message: 'No posts yet',
      icon: FontAwesomeIcons.compass,
      actionLabel: 'New post',
      actionIcon: FontAwesomeIcons.plus,
      onAction: () => showCreatePostSheet(context),
      variant: UiEmptyStateVariant.hero,
    );
  }
}
