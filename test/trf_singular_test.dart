import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/l10n.dart';

void main() {
  test('영어 화면 단수', () {
    UiLang.setForTest('en', {'{0}편': '{0} episodes', '{0}편 · 통과 {1}': '{0} episodes · {1} passed'});
    expect(trf('{0}편', [1]), '1 episode');
    expect(trf('{0}편', [11]), '11 episodes');
    expect(trf('{0}편', [3]), '3 episodes');
    expect(trf('{0}편 · 통과 {1}', [1, 0]), '1 episode · 0 passed');
  });
}
