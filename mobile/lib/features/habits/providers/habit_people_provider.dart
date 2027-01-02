import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/api/page.dart';
import 'package:upfler_mobile/features/habits/data/habit_templates_repository.dart';
import 'package:upfler_mobile/features/profile/models/follow_list_item.dart';
import 'package:upfler_mobile/features/profile/providers/follow_list_provider.dart';

class HabitPeopleController extends PeopleListController {
  HabitPeopleController(this.templateId);

  final String templateId;

  @override
  String get source => FollowSources.habit;

  @override
  Future<Page<FollowListItem>> fetchPage(int page) => ref
      .read(habitTemplatesRepositoryProvider)
      .fetchPeople(templateId, page: page, size: followListPageSize);
}

final habitPeopleProvider = AsyncNotifierProvider.autoDispose
    .family<HabitPeopleController, FollowListState, String>(
      HabitPeopleController.new,
      retry: (_, _) => null,
    );
