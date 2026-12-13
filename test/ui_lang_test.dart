import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hungarian_universe/core/l10n.dart';

/// 화면 언어 29개: 한국어 + 번역 20개 + 베트남어(12-03) + 12-13 추가 7개(한국어앱의 8개에서 헝가리어만 뺌).
/// 가르치는 말(헝가리어)은 목록에 없다.
void main() {
  test('화면 언어 목록 29개, 헝가리어는 없음, 12-13 추가 7개는 끝에, 아랍어·페르시아어만 RTL', () {
    final codes = UiLang.langs.map((l) => l.$1).toList();
    expect(codes.length, 29);
    expect(codes.toSet().length, 29);
    expect(codes.first, 'ko');
    expect(codes, contains('vi'));
    expect(codes, contains('zh-Hant'));
    expect(codes, isNot(contains('hu')));
    expect(codes.sublist(22), ['zh-Hans', 'ru', 'tr', 'pl', 'el', 'ar', 'fa']);
    expect(codes.where(UiLang.isRtl).toList(), ['ar', 'fa']);
    UiLang.setForTest('ar', const {});
    expect(UiLang.rtl, isTrue);
    expect(arrowFwd, '←');
    UiLang.setForTest('en', const {});
    expect(UiLang.rtl, isFalse);
    expect(arrowFwd, '→');
    UiLang.setForTest('ko', const {});
  });

  test('옛 中文(간체) 설정은 간체(zh-Hans)로 이어받는다', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({'hu_app_lang': 'zh'});
    await UiLang.init();
    expect(UiLang.code, 'zh-Hans');
    SharedPreferences.setMockInitialValues({'hu_ui_lang': 'zh'});
    await UiLang.init();
    expect(UiLang.code, 'zh-Hans');
    SharedPreferences.setMockInitialValues({'hu_app_lang': 'en'});
    await UiLang.init();
    expect(UiLang.code, 'en');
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
