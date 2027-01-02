import 'package:flutter/services.dart';

final _listItem = RegExp(r'^([ \t]*)([-*+]|\d{1,9}[.)])( +)(\[[ xX]\] +)?');

({int start, int end, RegExpMatch match})? _itemAt(String text, int caret) {
  final start = caret == 0 ? 0 : text.lastIndexOf('\n', caret - 1) + 1;
  final nextBreak = text.indexOf('\n', caret);
  final end = nextBreak == -1 ? text.length : nextBreak;
  final match = _listItem.firstMatch(text.substring(start, end));
  if (match == null || caret < start + match.end) return null;
  return (start: start, end: end, match: match);
}

String _nextBullet(String bullet) {
  final number = int.tryParse(bullet.substring(0, bullet.length - 1));
  return number == null
      ? bullet
      : '${number + 1}${bullet.substring(bullet.length - 1)}';
}

TextEditingValue _edited(String text, int caret) => TextEditingValue(
  text: text,
  selection: TextSelection.collapsed(offset: caret),
);

TextEditingValue? continueList(String text, int caret) {
  final item = _itemAt(text, caret);
  if (item == null) return null;
  final (:start, :end, :match) = item;
  if (text.substring(start + match.end, end).trim().isEmpty) {
    return _edited(text.replaceRange(start, end, ''), start);
  }
  final checkbox = match[4] == null ? '' : '[ ] ';
  final inserted = '\n${match[1]}${_nextBullet(match[2]!)}${match[3]}$checkbox';
  return _edited(
    text.replaceRange(caret, caret, inserted),
    caret + inserted.length,
  );
}

TextEditingValue? removeListMarker(String text, int caret) {
  final item = _itemAt(text, caret);
  if (item == null || caret != item.start + item.match.end) return null;
  return _edited(text.replaceRange(item.start, caret, ''), item.start);
}

class ListEditingFormatter extends TextInputFormatter {
  const ListEditingFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final before = oldValue.selection;
    final after = newValue.selection;
    if (!before.isValid ||
        !before.isCollapsed ||
        !after.isValid ||
        !after.isCollapsed) {
      return newValue;
    }
    final caret = after.baseOffset;
    final text = newValue.text;
    if (text.substring(caret) != oldValue.text.substring(before.baseOffset)) {
      return newValue;
    }
    if (text.length == oldValue.text.length - 1) {
      return removeListMarker(oldValue.text, before.baseOffset) ?? newValue;
    }
    final addedBreaks =
        '\n'.allMatches(text).length - '\n'.allMatches(oldValue.text).length;
    if (addedBreaks != 1 || caret == 0 || text[caret - 1] != '\n') {
      return newValue;
    }
    return continueList(text.replaceRange(caret - 1, caret, ''), caret - 1) ??
        newValue;
  }
}
