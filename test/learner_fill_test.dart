import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/services/learner_prefs.dart';

void main() {
  test('이름·나라 빈칸에 기호가 남지 않는다', () {
    LearnerPrefs.name.value = '';
    UiLang.setForTest('ko', {});
    expect(LearnerPrefs.fill('{name}. {country}ból jöttem.'), 'Alex. Koreából jöttem.');
    expect(LearnerPrefs.fill('{name}. {country}에서 왔어.', ko: true), '알렉스. 한국에서 왔어.');
    expect(LearnerPrefs.fill('{name}. {country}볼 요뗌.', ko: true), '알렉스. 코레아볼 요뗌.');
    UiLang.setForTest('fr', {});
    expect(LearnerPrefs.fill("{name}. Je viens de {country}.", ko: true), 'Alex. Je viens de Corée.');
    LearnerPrefs.name.value = 'Mina';
    expect(LearnerPrefs.fill('{name}. {country}ból jöttem.'), 'Mina. Koreából jöttem.');
    LearnerPrefs.name.value = '';
  });
}
