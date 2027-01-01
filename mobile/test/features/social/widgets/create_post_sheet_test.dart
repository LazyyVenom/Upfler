import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:upfler_mobile/features/social/widgets/create_post_sheet.dart';
import 'package:upfler_mobile/features/social/widgets/composer_item_row.dart';
import 'package:upfler_mobile/shared/widgets/ui_button.dart';

import '../../../support/fake_responder_adapter.dart';
import '../support/social_test_support.dart';

Future<void> _pumpForm(
  WidgetTester tester,
  FakeResponderAdapter adapter,
) async {
  useTallSurface(tester);
  await pumpSocialApp(
    tester,
    adapter: adapter,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(body: Text('HOME')),
        routes: [
          GoRoute(
            path: 'compose',
            builder: (context, state) => const Scaffold(
              body: SingleChildScrollView(child: CreatePostForm()),
            ),
          ),
        ],
      ),
    ],
    location: '/compose',
  );
  await tester.pumpAndSettle();
}

Map<String, dynamic> _log(
  String id,
  String name, {
  String publishingType = 'PUBLIC',
  bool alreadyPosted = false,
}) => {
  'id': id,
  'attachment_type': 'HABIT_LOG',
  'publishing_type': publishingType,
  'already_posted': alreadyPosted,
  'snapshot_data': {
    'habit_name': name,
    'logged_value': 5.0,
    'target_value': 5.0,
    'unit': 'km',
    'streak_days': 3,
  },
};

FakeResponderAdapter _adapter([List<Object> suggestions = const []]) =>
    FakeResponderAdapter((options) {
      if (options.path == '/social/posts/suggestions') {
        return (200, suggestions);
      }
      if (options.method == 'POST') return (201, postJson());
      if (options.path == '/habits/me' || options.path == '/habits/logs') {
        return (200, <Object>[]);
      }
      return (200, pageJson(<Object>[]));
    });

Map<String, dynamic> _sent(FakeResponderAdapter adapter) =>
    adapter.requests.singleWhere((r) => r.method == 'POST').json!
        as Map<String, dynamic>;

UiButton _postButton(WidgetTester tester) =>
    tester.widget<UiButton>(find.widgetWithText(UiButton, 'Post'));

bool _selected(WidgetTester tester, String label) => tester
    .widget<ComposerItemRow>(find.widgetWithText(ComposerItemRow, label))
    .selected;

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Finder get _titleField => find.byType(TextField).at(0);
Finder get _secondField => find.byType(TextField).at(1);

void main() {
  testWidgets('starts typing in the title, with details closed', (
    tester,
  ) async {
    await _pumpForm(tester, _adapter());

    tester.testTextInput.enterText('My title');
    await tester.pump();

    expect(tester.widget<TextField>(_titleField).controller?.text, 'My title');
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('posts the logs of today in one tap', (tester) async {
    final adapter = _adapter([
      _log('l1', 'Run'),
      _log('l2', 'Read', alreadyPosted: true),
    ]);
    await _pumpForm(tester, adapter);

    expect(_selected(tester, 'Run'), isTrue);
    expect(_selected(tester, 'Read'), isFalse);
    await _tap(tester, 'Post');

    final body = _sent(adapter);
    expect(body['publishing_type'], 'PUBLIC');
    final attachment = (body['attachments'] as List).single as Map;
    expect(attachment['attachment_type'], 'HABIT_LOG');
    expect(attachment['habit_log_id'], 'l1');
  });

  testWidgets('never picks a habit that is less public than the post', (
    tester,
  ) async {
    await _pumpForm(
      tester,
      _adapter([_log('l1', 'Journal', publishingType: 'FRIENDS')]),
    );
    expect(_selected(tester, 'Journal'), isFalse);

    await _tap(tester, 'Friends');
    expect(_selected(tester, 'Journal'), isTrue);

    await _tap(tester, 'Journal');
    await _tap(tester, 'Journal');
    await _tap(tester, 'Public');
    expect(_selected(tester, 'Journal'), isFalse);
  });

  testWidgets('needs a title, details or progress to post', (tester) async {
    await _pumpForm(tester, _adapter());
    expect(_postButton(tester).onPressed, isNull);

    await tester.enterText(_titleField, '   ');
    await tester.pumpAndSettle();
    expect(_postButton(tester).onPressed, isNull);

    await tester.enterText(_titleField, 'Week 3');
    await tester.pumpAndSettle();
    expect(_postButton(tester).onPressed, isNotNull);

    await tester.enterText(_titleField, '');
    await _tap(tester, 'Add details');
    await tester.enterText(_secondField, 'Read 20 pages');
    await tester.pumpAndSettle();
    expect(_postButton(tester).onPressed, isNotNull);
  });

  testWidgets('a title-only post sends trimmed title and empty content', (
    tester,
  ) async {
    final adapter = _adapter();
    await _pumpForm(tester, adapter);

    await tester.enterText(_titleField, '  Week 3  ');
    await tester.pumpAndSettle();
    await _tap(tester, 'Post');

    expect(_sent(adapter)['title'], 'Week 3');
    expect(_sent(adapter)['content'], '');
  });

  testWidgets('bold wraps at the cursor and keeps the text when closed', (
    tester,
  ) async {
    await _pumpForm(tester, _adapter());
    await _tap(tester, 'Add details');
    await tester.enterText(_secondField, 'Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bold'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(_secondField).controller?.text,
      'Hello****',
    );

    await _tap(tester, 'Hide details');
    expect(find.text('Edit details'), findsOneWidget);
  });

  testWidgets('typing something new adds it as a learning', (tester) async {
    final adapter = _adapter();
    await _pumpForm(tester, adapter);

    await _tap(tester, 'Add progress');
    tester.testTextInput.enterText(' Plan tonight ');
    await tester.pumpAndSettle();
    await _tap(tester, 'New learning: Plan tonight');
    expect(_selected(tester, 'Plan tonight'), isTrue);
    await _tap(tester, 'Post');

    final attachment = (_sent(adapter)['attachments'] as List).single as Map;
    expect((attachment['new_learning'] as Map)['title'], 'Plan tonight');
  });

  testWidgets('the audience is public or friends', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpForm(tester, _adapter());

    expect(find.bySemanticsLabel('Audience'), findsOneWidget);
    expect(find.text('Public'), findsOneWidget);
    expect(find.text('Friends'), findsOneWidget);
    expect(find.text('Private'), findsNothing);
    semantics.dispose();
  });

  testWidgets('Post stays above the keyboard when there are many logs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    addTearDown(tester.view.reset);
    await pumpSocialApp(
      tester,
      adapter: _adapter([for (var i = 0; i < 8; i++) _log('l$i', 'Habit $i')]),
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => showCreatePostSheet(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ],
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'Open');

    final post = find.widgetWithText(UiButton, 'Post').hitTestable();
    expect(post, findsOneWidget);
    expect(tester.getBottomLeft(post).dy, lessThan(844 - 336));
  });
}
