import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/prefs.dart';
import 'package:hungarian_universe/screens/word_quiz_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 단어표 고침(12-26) — 거친 말·글자·이름·다른 언어 조각이 카드에 없고, 독음과 단어장이 서로 맞는다.
void main() {
  Map<String, dynamic> read(String p) => json.decode(File('assets/data/$p').readAsStringSync()) as Map<String, dynamic>;
  final top = (read('freq/cliff_words_hu.json')['words'] as List).cast<Map<String, dynamic>>();
  final lex = read('vocab/lexicon_hu.json')['words'] as Map<String, dynamic>;

  test('빼기로 한 낱말이 카드에 없다', () {
    final words = {for (final w in top) w['word']};
    for (final x in ['rohadék', 'rohadt', 'fene', 'franc', 'pofa', 'kurva', 'jack', 'john', 'sam', 'the', 'you', 't', 'len', 'ot', 'mrs', 'dolgoz']) {
      expect(words.contains(x), isFalse, reason: x);
    }
    expect(words.containsAll(['dolgozik', 'éjszaka', 'bűn']), isTrue);
  });

  test('카드와 단어장의 독음·뜻이 같고 빈 것이 없다', () {
    for (final w in top.where((w) => !'${w['word']}'.startsWith('-'))) {
      final e = lex['${w['word']}'.toLowerCase()] as Map<String, dynamic>?;
      expect(e, isNotNull, reason: '${w['word']}');
      expect((w['rd'], w['ko']), (e!['rd'], e['ko']), reason: '${w['word']}');
      expect('${w['rd']}${w['ko']}', isNotEmpty);
    }
    String rd(String w) => '${(lex[w] as Map)['rd']}';
    expect([for (final w in ['több', 'idő', 'figyel', 'jön', 'megye']) rd(w)], ['퇴브', '이되', '피젤', '욘', '메제']);
  });

  testWidgets('틀린 낱말 기록은 바로잡은 낱말로 이어진다', (t) async {
    SharedPreferences.setMockInitialValues({});
    final p = await Prefs.getInstance();
    await p.setStringList('word_quiz_wrong', ['dolgoz', 'jó']);
    await t.pumpWidget(const MaterialApp(home: GairaigoQuizScreen(words: [GQWord('dolgozik', '돌고직', '일하다'), GQWord('jó', '요', '좋은')])));
    await t.pump();
    expect(p.getStringList('word_quiz_wrong')!.toSet(), {'dolgozik', 'jó'});
  });
}
