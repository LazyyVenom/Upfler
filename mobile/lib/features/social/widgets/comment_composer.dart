import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:upfler_mobile/core/api/api_error.dart';
import 'package:upfler_mobile/core/session/session_controller.dart';
import 'package:upfler_mobile/features/social/models/post_comment.dart';
import 'package:upfler_mobile/features/social/models/post_text.dart';
import 'package:upfler_mobile/features/social/providers/post_comments_provider.dart';
import 'package:upfler_mobile/features/social/utils/social_actions.dart';
import 'package:upfler_mobile/features/social/widgets/mention_text_field.dart';
import 'package:upfler_mobile/shared/theme/ui.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';
import 'package:upfler_mobile/shared/widgets/ui_input.dart';
import 'package:upfler_mobile/shared/widgets/ui_text.dart';
import 'package:upfler_mobile/shared/widgets/ui_toast.dart';

const commentMaxLength = 2000;

String _handle(PostComment comment) => '@${comment.author.username} ';

class CommentComposer extends ConsumerStatefulWidget {
  const CommentComposer({super.key, required this.postId, this.focusNode});

  final String postId;
  final FocusNode? focusNode;

  @override
  ConsumerState<CommentComposer> createState() => _CommentComposerState();
}

class _CommentComposerState extends ConsumerState<CommentComposer> {
  final _controller = TextEditingController();
  final _ownFocus = FocusNode();

  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;
    final toast = UiToast.of(context);
    final notifier = ref.read(postCommentsProvider(widget.postId).notifier);
    _controller.clear();
    try {
      await notifier.add(content);
    } catch (error) {
      if (isCancelled(error)) return;
      if (mounted) _restore(content);
      toast.push(text: apiErrorMessage(error, 'Could not post comment'));
    }
  }

  void _restore(String content) {
    final replyTo = ref.read(postCommentsProvider(widget.postId)).replyTo;
    final current = _controller.text;
    final untouched =
        !hasPostText(current) ||
        (replyTo != null && current == _handle(replyTo));
    final text = untouched ? content : '$content\n$current';
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _onReplyChanged(PostComment? previous, PostComment? next) {
    if (previous != null && _controller.text == _handle(previous)) {
      _controller.clear();
    }
    if (next == null) return;
    if (next.parentId != null && !hasPostText(_controller.text)) {
      final handle = _handle(next);
      _controller.value = TextEditingValue(
        text: handle,
        selection: TextSelection.collapsed(offset: handle.length),
      );
    }
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final replyTo = ref.watch(
      postCommentsProvider(widget.postId).select((s) => s.replyTo),
    );
    ref.listen<PostComment?>(
      postCommentsProvider(widget.postId).select((s) => s.replyTo),
      _onReplyChanged,
    );
    final isSignedIn = ref.watch(sessionProvider.select((s) => s.isSignedIn));
    return Container(
      padding: const EdgeInsets.fromLTRB(
        UiSpace.s4,
        UiSpace.s2_5,
        UiSpace.s4,
        UiSpace.s2_5,
      ),
      decoration: BoxDecoration(
        color: ui.base,
        border: Border(top: BorderSide(color: ui.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (replyTo != null)
            Row(
              children: [
                Expanded(
                  child: UiText(
                    'Replying to ${replyTo.author.name}',
                    size: UiTextSize.xs,
                    color: ui.textMuted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                UiIconButton(
                  icon: const FaIcon(
                    FontAwesomeIcons.xmark,
                    size: UiIconSize.sm,
                  ),
                  semanticLabel: 'Cancel reply',
                  variant: UiButtonVariant.ghost,
                  size: UiButtonSize.xs,
                  onPressed: () => ref
                      .read(postCommentsProvider(widget.postId).notifier)
                      .replyTo(null),
                ),
              ],
            ),
          if (isSignedIn)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: UiSpace.s2,
              children: [
                Expanded(
                  child: MentionTextField(
                    key: const ValueKey('comment-input'),
                    controller: _controller,
                    focusNode: _focus,
                    hint: replyTo == null ? 'Add a comment…' : 'Add a reply…',
                    minLines: 1,
                    maxLines: 5,
                    maxLength: commentMaxLength,
                    size: UiInputSize.sm,
                    suggestionsAbove: true,
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) => UiIconButton(
                    key: const ValueKey('comment-send'),
                    icon: const FaIcon(
                      FontAwesomeIcons.arrowUp,
                      size: UiIconSize.sm,
                    ),
                    semanticLabel: 'Post comment',
                    size: UiButtonSize.sm,
                    onPressed: hasPostText(value.text) ? _send : null,
                  ),
                ),
              ],
            )
          else
            UiButton(
              label: 'Sign in to comment',
              size: UiButtonSize.sm,
              fullWidth: true,
              onPressed: () => goToLogin(context),
            ),
        ],
      ),
    );
  }
}
