import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:upfler_mobile/features/social/utils/list_editing.dart';

TextEditingValue _at(String marked) => TextEditingValue(
  text: marked.replaceFirst('|', ''),
  selection: TextSelection.collapsed(offset: marked.indexOf('|')),
);

String _type(String before, String after) {
  final value = const ListEditingFormatter().formatEditUpdate(
    _at(before),
    _at(after),
  );
  return value.text.replaceRange(
    value.selection.baseOffset,
    value.selection.baseOffset,
    '|',
  );
}

void main() {
  test('Enter continues lists and ends them on an empty item', () {
    const cases = {
      '- one|': '- one\n- |',
      '- one| two': '- one\n- | two',
      'hi\n  * one|\nbye': 'hi\n  * one\n  * |\nbye',
      '9. nine|': '9. nine\n10. |',
      '- [x] done|': '- [x] done\n- [ ] |',
      '- one\n- |': '- one\n|',
      'plain|': 'plain\n|',
      '|- one': '\n|- one',
    };
    cases.forEach((before, after) {
      expect(
        _type(before, before.replaceFirst('|', '\n|')),
        after,
        reason: before,
      );
    });
  });

  test('Backspace after a marker removes the whole marker', () {
    expect(_type('- one\n- |', '- one\n-|'), '- one\n|');
    expect(_type('- [ ] |', '- [ ]|'), '|');
    expect(_type('- one|', '- on|'), '- on|');
  });

  test('normal typing and pasted lines stay as they are', () {
    expect(_type('- one|', '- ones|'), '- ones|');
    expect(_type('- |', '- a\nb\nc|'), '- a\nb\nc|');
  });
}
