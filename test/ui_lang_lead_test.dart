import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';

void main() {
  test('앞 그림 글자 떼고 옮김', () {
    UiLang.setForTest('en', {'új = 새로운': 'új = new', '수업 끝나고': 'After class', '인사·기본': 'Greetings · basics', '-ból/-ből = ~에서': '-ból/-ből = from'});
    expect(UiLang.tr('💡 új = 새로운'), '💡 új = new');
    expect(UiLang.tr('☕ 수업 끝나고'), '☕ After class');
    expect(UiLang.tr('👋 인사·기본'), '👋 Greetings · basics');
    expect(UiLang.tr('💡 없는 말'), '💡 없는 말');
    expect(UiLang.tr('új = 새로운'), 'új = new');
    expect(UiLang.tr('💡 -ból/-ből = ~에서'), '💡 -ból/-ből = from');
  });
}
