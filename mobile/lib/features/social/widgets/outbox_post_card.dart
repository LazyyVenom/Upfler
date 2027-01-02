import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:upfler_mobile/features/social/models/outbox_post.dart';
import 'package:upfler_mobile/features/social/providers/social_feed_provider.dart';
import 'package:upfler_mobile/features/social/utils/social_actions.dart';
import 'package:upfler_mobile/features/social/widgets/feed_post_card.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';

class OutboxPostCard extends ConsumerWidget {
  const OutboxPostCard({super.key, required this.entry});

  final OutboxPost entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(socialFeedProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: UiSpace.s2,
      children: [
        ExcludeSemantics(
          child: IgnorePointer(
            child: Opacity(opacity: 0.6, child: FeedPostCard(post: entry.post)),
          ),
        ),
        if (entry.failed)
          Row(
            spacing: UiSpace.s2,
            children: [
              Expanded(
                child: UiText(
                  'Not posted',
                  size: UiTextSize.xs,
                  weight: UiWeight.medium,
                  color: context.ui.danger,
                ),
              ),
              UiButton(
                label: 'Discard',
                variant: UiButtonVariant.ghost,
                size: UiButtonSize.xs,
                onPressed: () => notifier.discardPost(entry.id),
              ),
              UiButton(
                label: 'Try again',
                variant: UiButtonVariant.secondary,
                size: UiButtonSize.xs,
                onPressed: () => runSocialAction(
                  context,
                  () => notifier.retryPost(entry.id),
                  failure: 'Could not post',
                ),
              ),
            ],
          ),
      ],
    );
  }
}
