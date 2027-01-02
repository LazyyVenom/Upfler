import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/analytics/analytics.dart';
import 'package:upfler_mobile/core/analytics/analytics_events.dart';
import 'package:upfler_mobile/core/session/freshness.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/analytics/providers/habit_stats_provider.dart';
import 'package:upfler_mobile/features/habits/data/habit_logs_repository.dart';
import 'package:upfler_mobile/features/habits/data/habits_repository.dart';
import 'package:upfler_mobile/features/habits/models/habit_enums.dart';
import 'package:upfler_mobile/features/habits/models/habit_log.dart';
import 'package:upfler_mobile/features/habits/models/take_habit_request.dart';
import 'package:upfler_mobile/features/habits/models/user_habit.dart';
import 'package:upfler_mobile/features/habits/providers/habit_logs_provider.dart';
import 'package:upfler_mobile/shared/utils/clock.dart';
import 'package:upfler_mobile/shared/utils/dates.dart';

class MyHabitsNotifier extends AsyncNotifier<List<UserHabit>> {
  DateTime? _fetchedAt;
  Future<void>? _refreshing;
  int _version = 0;

  @override
  Future<List<UserHabit>> build() async {
    final username = ref.watch(currentUsernameProvider);
    _fetchedAt = null;
    _refreshing = null;
    _version++;
    if (username == null) {
      return const [];
    }
    final habits = await ref.read(habitsRepositoryProvider).fetchMine();
    _fetchedAt = _now();
    return habits;
  }

  DateTime _now() => ref.read(clockProvider)();

  Future<void> refreshIfStale() async {
    if (state.isLoading ||
        _refreshing != null ||
        !isStale(_fetchedAt, _now())) {
      return;
    }
    await refresh();
  }

  Future<void> refresh() {
    final pending = _refresh();
    _refreshing = pending;
    return pending.whenComplete(() {
      if (identical(_refreshing, pending)) _refreshing = null;
    });
  }

  Future<void> _refresh() async {
    final user = ref.read(currentUsernameProvider);
    final next = await AsyncValue.guard(
      () => ref.read(habitsRepositoryProvider).fetchMine(),
    );
    if (!ref.isCurrentUser(user)) return;
    if (next.hasValue) {
      _fetchedAt = _now();
      _version++;
    }
    state = next;
  }

  void Function() _applyNow(
    List<UserHabit> Function(List<UserHabit> habits) change,
    List<UserHabit> Function(List<UserHabit> habits) revert,
  ) {
    final user = ref.read(currentUsernameProvider);
    final current = state.value;
    if (current == null) return () {};
    final version = _version;
    state = AsyncData(change(current));
    return () {
      final latest = ref.isCurrentUser(user) ? state.value : null;
      if (latest != null && version == _version) {
        state = AsyncData(revert(latest));
      }
    };
  }

  UserHabit? _find(String templateId) {
    for (final habit in state.value ?? const <UserHabit>[]) {
      if (habit.templateId == templateId) return habit;
    }
    return null;
  }

  Future<void> take(
    TakeHabitRequest request, {
    required String name,
    String? unitAbbreviation,
    String? source,
  }) async {
    final user = ref.read(currentUsernameProvider);
    final before = _find(request.templateId);
    final after = UserHabit(
      templateId: request.templateId,
      name: name,
      value: before?.value ?? 0,
      streak: before?.streak ?? 0,
      targetValue: request.targetValue,
      unitName: before?.unitName,
      unitAbbreviation: unitAbbreviation,
      targetType: request.targetType,
      publishingType: request.publishingType,
    );
    final undo = _applyNow(
      (habits) => before == null
          ? [...habits, after]
          : _replace(habits, request.templateId, (_) => after),
      (habits) => before == null
          ? _without(habits, request.templateId)
          : _replace(habits, request.templateId, (_) => before),
    );
    try {
      await ref.read(habitsRepositoryProvider).take(request);
    } catch (_) {
      undo();
      rethrow;
    }
    if (before == null) {
      ref.track(AnalyticsEvents.habitAdopted, {
        AnalyticsProps.templateId: request.templateId,
        AnalyticsProps.source: ?source,
      });
    }
    if (!ref.isCurrentUser(user)) return;
    _invalidateLogs(request.templateId);
    await refresh();
  }

  Future<void> remove(String templateId) async {
    final user = ref.read(currentUsernameProvider);
    final before = state.value ?? const <UserHabit>[];
    final index = before.indexWhere((h) => h.templateId == templateId);
    final undo = _applyNow(
      (habits) => _without(habits, templateId),
      (habits) => index == -1
          ? habits
          : ([...habits]..insert(index.clamp(0, habits.length), before[index])),
    );
    try {
      await ref.read(habitsRepositoryProvider).remove(templateId);
    } catch (_) {
      undo();
      rethrow;
    }
    if (!ref.isCurrentUser(user)) return;
    final current = state.value;
    if (current != null) state = AsyncData(_without(current, templateId));
  }

  Future<HabitLogResponse> logProgress(
    HabitLogCreate request, {
    HabitLogSource source = HabitLogSource.sheet,
  }) async {
    final user = ref.read(currentUsernameProvider);
    final today = todayKey(ref.read(profileTimeZoneProvider), now: _now());
    final change = request.date != today
        ? 0.0
        : request.mode == LogMode.increment
        ? request.value
        : request.value - (_find(request.templateId)?.value ?? 0);
    final undo = _addToValue(request.templateId, change);
    final HabitLogResponse response;
    try {
      response = await ref.read(habitLogsRepositoryProvider).create(request);
    } catch (_) {
      undo();
      rethrow;
    }
    ref.track(AnalyticsEvents.habitLogged, {
      AnalyticsProps.templateId: request.templateId,
      AnalyticsProps.source: source.name,
    });
    if (!ref.isCurrentUser(user)) return response;
    _invalidateLogs(request.templateId);
    await refresh();
    return response;
  }

  Future<void> removeLog(
    String logId, {
    required String templateId,
    double? previousValue,
  }) async {
    final user = ref.read(currentUsernameProvider);
    final current = _find(templateId)?.value;
    final undo = _addToValue(
      templateId,
      previousValue == null || current == null ? 0 : previousValue - current,
    );
    try {
      await ref.read(habitLogsRepositoryProvider).remove(logId);
    } catch (_) {
      undo();
      rethrow;
    }
    ref.track(AnalyticsEvents.habitLogUndone, {
      AnalyticsProps.templateId: templateId,
    });
    if (!ref.isCurrentUser(user)) return;
    _invalidateLogs(templateId);
    await refresh();
  }

  void Function() _addToValue(String templateId, double amount) {
    if (amount == 0) return () {};
    List<UserHabit> Function(List<UserHabit>) add(double amount) =>
        (habits) => _replace(
          habits,
          templateId,
          (habit) => habit.copyWith(value: math.max(0, habit.value + amount)),
        );
    return _applyNow(add(amount), add(-amount));
  }

  void _invalidateLogs(String templateId) {
    ref.invalidate(habitLogsForDayProvider);
    ref.invalidate(habitLogsProvider(templateId));
    ref.invalidate(habitStatsProvider);
  }
}

List<UserHabit> _without(List<UserHabit> habits, String templateId) => [
  for (final habit in habits)
    if (habit.templateId != templateId) habit,
];

List<UserHabit> _replace(
  List<UserHabit> habits,
  String templateId,
  UserHabit Function(UserHabit habit) update,
) => [
  for (final habit in habits)
    habit.templateId == templateId ? update(habit) : habit,
];

final myHabitsProvider =
    AsyncNotifierProvider<MyHabitsNotifier, List<UserHabit>>(
      MyHabitsNotifier.new,
    );
