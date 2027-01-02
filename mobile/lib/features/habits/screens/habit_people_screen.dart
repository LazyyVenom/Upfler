import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/features/habits/providers/habit_people_provider.dart';
import 'package:upfler_mobile/features/habits/providers/habit_template_provider.dart';
import 'package:upfler_mobile/features/profile/widgets/people_list_view.dart';
import 'package:upfler_mobile/shared/widgets/ui_app_bar.dart';
import 'package:upfler_mobile/shared/widgets/ui_page.dart';

class HabitPeopleScreen extends ConsumerWidget {
  const HabitPeopleScreen({super.key, required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = habitPeopleProvider(habitId);
    return UiPage(
      appBar: UiAppBar(
        title: ref.watch(habitTemplateProvider(habitId)).value?.name ?? 'Habit',
      ),
      body: PeopleListView(
        list: ref.watch(people),
        onLoadMore: () => ref.read(people.notifier).loadMore(),
        onRefresh: () {
          ref.invalidate(people);
          return ref.read(people.future);
        },
        onToggleFollow: (username) =>
            ref.read(people.notifier).toggleFollow(username),
      ),
    );
  }
}
