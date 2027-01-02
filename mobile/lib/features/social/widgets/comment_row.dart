import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:upfler_mobile/core/analytics/replay_mask.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/avatar/widgets/user_avatar.dart';
import 'package:upfler_mobile/features/moderation/models/report_target.dart';
import 'package:upfler_mobile/features/moderation/widgets/moderation_menu_button.dart';
import 'package:upfler_mobile/features/social/models/post_comment.dart';
import 'package:upfler_mobile/features/social/providers/post_comments_provider.dart';
import 'package:upfler_mobile/features/social/utils/drafts.dart';
import 'package:upfler_mobile/features/social/utils/social_actions.dart';
import 'package:upfler_mobile/features/social/widgets/mention_text.dart';
import 'package:upfler_mobile/shared/layout/tab_paths.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/utils/clock.dart';
import 'package:upfler_mobile/shared/utils/relative_time.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_confirm_dialog.dart';
import 'package:upfler_mobile/shared/widgets/ui_pressable.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';
import 'package:upfler_mobile/shared/widgets/ui_toast.dart';

class CommentRow extends ConsumerWidget {
  const CommentRow({super.key, required this.comment, this.replies = const []});

  final PostComment comment;
  final List<PostComment> replies;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final author = comment.author;
    final me = ref.watch(currentUsernameProvider);
    final authorPath = tabPath(context, 'users/${author.username}');
    final notifier = ref.read(postCommentsProvider(comment.postId).notifier);
    final open = ref.watch(
      postCommentsProvider(comment.postId)
          .select((s) => s.openThreads.contains(comment.id)),
    );
    final canAct = me != null && !comment.isSending;
    void openAuthor() => context.push(authorPath);

    final row = Padding(
      padding: EdgeInsets.symmetric(
        vertical: comment.parentId == null ? UiSpace.s2_5 : UiSpace.s1,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: UiSpace.s3,
        children: [
          UserAvatar(
            src: author.avatarUrl,
            name: author.name,
            username: author.username,
            size: comment.parentId == null ? AvatarSize.sm : AvatarSize.xs,
            onTap: openAuthor,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: UiSpace.s1,
              children: [
                GestureDetector(
                  onTap: openAuthor,
                  child: Row(
                    spacing: UiSpace.s1_5,
                    children: [
                      Flexible(
                        child: UiText(
                          author.name,
                          size: UiTextSize.sm,
                          weight: UiWeight.semibold,
                          color: ui.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Flexible(
                        child: UiText(
                          '@${author.username} · ${formatRelativeTime(comment.createdAt, now: ref.watch(clockProvider)(), timeZone: ref.watch(profileTimeZoneProvider), style: RelativeTimeStyle.feedPost)}',
                          size: UiTextSize.xs,
                          color: ui.textMuted,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                ReplayMask(
                  child: MentionText(
                    comment.content,
                    mentions: comment.mentions,
                  ),
                ),
                Wrap(
                  spacing: UiSpace.s4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (canAct || comment.likesCount > 0)
                      _CommentLink(
                        key: ValueKey('comment-like-${comment.id}'),
                        label: comment.likesCount > 0
                            ? '${comment.likesCount}'
                            : '',
                        semanticLabel:
                            '${comment.liked ? 'Unlike' : 'Like'} ${author.name}\'s comment, ${comment.likesCount} likes',
                        icon: comment.liked
                            ? FontAwesomeIcons.solidHeart
                            : FontAwesomeIcons.heart,
                        iconSize: UiIconSize.sm,
                        active: comment.liked,
                        onTap: me == null
                            ? null
                            : () => runSocialAction(
                                context,
                                () => notifier.toggleLike(comment),
                                failure: 'Could not update like',
                              ),
                      ),
                    if (canAct)
                      _CommentLink(
                        label: 'Reply',
                        semanticLabel: 'Reply to ${author.name}',
                        onTap: () => notifier.replyTo(comment),
                      ),
                    if (replies.isNotEmpty)
                      _CommentLink(
                        label: open
                            ? 'Hide replies'
                            : replies.length == 1
                            ? 'View 1 reply'
                            : 'View ${replies.length} replies',
                        icon: open
                            ? FontAwesomeIcons.chevronUp
                            : FontAwesomeIcons.chevronDown,
                        onTap: () => notifier.toggleThread(comment.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (comment.canDelete)
            UiIconButton(
              key: ValueKey('comment-delete-${comment.id}'),
              icon: const FaIcon(FontAwesomeIcons.trash, size: UiIconSize.sm),
              semanticLabel: 'Delete comment',
              variant: UiButtonVariant.ghost,
              size: UiButtonSize.xs,
              onPressed: () => _confirmDelete(context, ref),
            )
          else if (canAct && me.toLowerCase() != author.username.toLowerCase())
            ModerationMenuButton(
              key: ValueKey('comment-more-${comment.id}'),
              username: author.username,
              reportTarget: CommentReportTarget(comment.id),
              reportLabel: 'Report comment',
              blockLabel: 'Block @${author.username}',
            ),
        ],
      ),
    );
    if (comment.isSending) return Opacity(opacity: 0.6, child: row);
    if (!open || replies.isEmpty) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        Padding(
          padding: const EdgeInsets.only(
            left: AvatarSize.sm + UiSpace.s3,
            bottom: UiSpace.s2,
          ),
          child: Column(
            children: [
              for (final reply in replies)
                CommentRow(key: ValueKey(reply.id), comment: reply),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showUiConfirm(
      context,
      title: 'Delete this comment?',
      message: replies.isEmpty ? null : 'Its replies will be deleted too.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final toast = UiToast.of(context);
    final notifier = ref.read(postCommentsProvider(comment.postId).notifier);
    try {
      await notifier.remove(comment.id);
    } catch (error) {
      if (isCancelled(error)) return;
      toast.push(text: apiErrorMessage(error, 'Could not delete comment'));
    }
  }
}

class _CommentLink extends StatelessWidget {
  const _CommentLink({
    super.key,
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.icon,
    this.iconSize = UiIconSize.micro,
    this.active = false,
  });

  final String label;
  final String? semanticLabel;
  final FaIconData? icon;
  final double iconSize;
  final bool active;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = active ? ui.text : ui.textMuted;
    return Semantics(
      button: onTap != null,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: UiPressable(
        onTap: onTap,
        builder: (context, pressed) => Padding(
          padding: const EdgeInsets.symmetric(vertical: UiSpace.s1_5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: UiSpace.s1_5,
            children: [
              if (icon case final icon?)
                FaIcon(icon, size: iconSize, color: pressed ? ui.text : color),
              if (label.isNotEmpty)
                UiText(
                  label,
                  size: UiTextSize.xs,
                  weight: UiWeight.semibold,
                  color: pressed ? ui.text : color,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
