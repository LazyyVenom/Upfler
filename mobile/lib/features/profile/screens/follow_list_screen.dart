import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/features/profile/models/follow_list_mode.dart';
import 'package:upfler_mobile/features/profile/providers/follow_list_provider.dart';
import 'package:upfler_mobile/features/profile/widgets/people_list_view.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_swipe_tabs.dart';
import 'package:upfler_mobile/shared/widgets/ui_tabs.dart';
import 'package:upfler_mobile/shared/widgets/ui_app_bar.dart';
import 'package:upfler_mobile/shared/widgets/ui_page.dart';

class FollowListScreen extends ConsumerStatefulWidget {
  const FollowListScreen({
    super.key,
    required this.username,
    required this.mode,
  });

  final String username;
  final FollowListMode mode;

  @override
  ConsumerState<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends ConsumerState<FollowListScreen> {
  final _drag = ValueNotifier<double>(0);
  late FollowListMode _mode = widget.mode;

  FollowListKey get _key => (username: widget.username, mode: _mode);

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(followListProvider(_key));

    return UiPage(
      appBar: UiAppBar(title: '@${widget.username}'),
      body: UiSwipeTabs(
        index: _mode.index,
        count: FollowListMode.values.length,
        drag: _drag,
        onChanged: (index) => _select(FollowListMode.values[index]),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: UiSpace.s4),
              child: UiTabs(
                tabs: const [
                  UiTab(label: 'Followers'),
                  UiTab(label: 'Following'),
                ],
                selectedIndex: _mode.index,
                variant: UiTabsVariant.underline,
                drag: _drag,
                onChanged: (index) => _select(FollowListMode.values[index]),
              ),
            ),
            const SizedBox(height: UiSpace.s3),
            Expanded(
              child: UiSwipeSlide(
                child: PeopleListView(
                  list: list,
                  onLoadMore: () =>
                      ref.read(followListProvider(_key).notifier).loadMore(),
                  onRefresh: () {
                    ref.invalidate(followListProvider(_key));
                    return ref.read(followListProvider(_key).future);
                  },
                  onToggleFollow: (username) => ref
                      .read(followListProvider(_key).notifier)
                      .toggleFollow(username),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _select(FollowListMode mode) {
    if (mode == _mode) return;
    setState(() => _mode = mode);
  }
}
