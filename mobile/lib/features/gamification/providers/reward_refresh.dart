import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/core/models/reward_summary.dart';
import 'package:upfler_mobile/features/pets/providers/pet_quote_provider.dart';
import 'package:upfler_mobile/features/pets/providers/pet_reaction_provider.dart';
import 'package:upfler_mobile/features/pets/providers/pets_provider.dart';

void refreshAfterRewards(Ref ref, RewardSummary? rewards) =>
    refreshAfterRewardsIn(ref.container, rewards);

void refreshAfterRewardsFromWidget(WidgetRef ref, RewardSummary? rewards) =>
    refreshAfterRewardsIn(
      ProviderScope.containerOf(ref.context, listen: false),
      rewards,
    );

void refreshAfterRewardsIn(
  ProviderContainer container,
  RewardSummary? rewards,
) {
  container.invalidate(petQuoteProvider);
  unawaited(container.read(petsProvider.notifier).fetchPets());
  if ((rewards?.petXp ?? 0) > 0) {
    container.read(petReactionProvider.notifier).react();
  }
}
