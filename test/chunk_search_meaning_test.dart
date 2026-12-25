import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/services/chunk_index_service.dart';

/// 청크 검색 — 화면에 보이는 뜻(고른 화면 언어)으로도 찾는다(12-26).
void main() {
  const all = [
    IndexedSentence('Jó reggelt!', '', '좋은 아침!', '', 'female'),
    IndexedSentence('Kezdjük!', '', '시작하자!', '', 'female'),
  ];
  List<String> find(String q) => [for (final s in ChunkIndexService.byMeaning(all, q)) s.tl];

  test('영어 화면', () {
    UiLang.setForTest('en', {'좋은 아침!': 'Good morning!', '시작하자!': "Let's start!"});
    expect(find('MORN'), ['Jó reggelt!']);
    expect(find('good morning'), ['Jó reggelt!']);
    expect(find('art'), isEmpty);
    expect(find('?('), isEmpty);
  });
  test('일본어 화면은 글자 가운데서도 찾는다', () {
    UiLang.setForTest('ja', {'좋은 아침!': 'いい朝だね！'});
    expect(find('朝'), ['Jó reggelt!']);
  });
  test('한국어 화면은 옛길(뜻·독음)을 쓴다', () {
    UiLang.setForTest('ko', {});
    expect(find('morning'), isEmpty);
  });
}
