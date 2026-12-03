import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/l10n.dart';

/// 화면 언어 22개(12-03): 한국어 + 번역 20개 + 베트남어. 가르치는 말(헝가리어)은 목록에 없다.
void main() {
  test('화면 언어 목록 22개, 헝가리어는 없음', () {
    final codes = UiLang.langs.map((l) => l.$1).toList();
    expect(codes.length, 22);
    expect(codes.toSet().length, 22);
    expect(codes.first, 'ko');
    expect(codes, contains('vi'));
    expect(codes, contains('zh-Hant'));
    expect(codes, isNot(contains('hu')));
  });

  test('tr·trf 는 묶음에서 찾고, 없으면 한국어 그대로', () {
    UiLang.setForTest('en', {'단어': 'Words', '{0}개': '{0} items'});
    expect(tr('단어'), 'Words');
    expect(tr('없는 문구'), '없는 문구');
    expect(trf('{0}개', [3]), '3 items');
    expect(trf('{0}편', [3]), '3편');
    expect(tr('Szia'), 'Szia');
    UiLang.setForTest('ko', const {});
    expect(tr('단어'), '단어');
  });
}
