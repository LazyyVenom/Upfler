import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/habits/data/habit_templates_repository.dart';
import 'package:upfler_mobile/features/habits/models/habit_template.dart';

const suggestedHabitsSize = 4;

final suggestedHabitsProvider = FutureProvider<List<HabitTemplate>>((ref) {
  if (ref.watch(currentUsernameProvider) == null) {
    return Future.value(const []);
  }
  return ref
      .watch(habitTemplatesRepositoryProvider)
      .fetchSuggested(size: suggestedHabitsSize);
});
