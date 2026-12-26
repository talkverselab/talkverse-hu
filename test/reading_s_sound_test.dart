import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 헝가리어 s·ss 는 sh 소리 — 읽기 칸에 세·써 로 적지 않는다(12-26).
void main() {
  Map<String, dynamic> load(String p) => json.decode(File('assets/data/$p').readAsStringSync()) as Map<String, dynamic>;
  final rd = <String, String>{
    for (final e in load('freq/cliff_words_hu.json')['words'] as List) '${e['word']}': '${e['rd']}',
  };
  final lex = load('vocab/lexicon_hu.json')['words'] as Map<String, dynamic>;

  test('지적받은 낱말', () {
    const want = {
      'esély': '에셰이', 'mesél': '메셸', 'viselkedik': '비셸케딕', 'visel': '비셸', 'esetleg': '에셰틀렉',
      'baleset': '벌레셰트', 'édesem': '에데솀', 'lassan': '러션',
      'segítség': '셰기첵', 'lehetséges': '레헤체게시', 'tartsd': '터르치드', 'miss': '미스', // ts 는 한 소리 ㅊ
    };
    want.forEach((w, r) {
      expect(rd[w], r);
      expect((lex[w] as Map)['rd'], r);
    });
  });

  test('성·욕설 낱말은 단어 카드에 없다', () {
    for (final w in ['szex', 'rohadék', 'rohadt', 'fene', 'franc', 'pofa']) {
      expect(rd.containsKey(w), isFalse, reason: w);
    }
  });

  test('s 만 든 낱말의 읽기에 ㅆ·세 가 없다', () {
    int jung(int c) => (c - 0xAC00) % 588 ~/ 28;
    int cho(int c) => (c - 0xAC00) ~/ 588;
    var n = 0;
    void check(String w, String r) {
      final low = w.toLowerCase();
      if (!low.contains('s') || RegExp('[zxc]').hasMatch(low) || low.startsWith('-')) return;
      n++;
      for (final c in r.runes.where((c) => c >= 0xAC00 && c <= 0xD7A3)) {
        expect(cho(c) == 10 || (cho(c) == 9 && const [0, 4, 5, 8].contains(jung(c))), isFalse, reason: '$w $r');
      }
    }

    rd.forEach(check);
    lex.forEach((w, e) => check(w, '${(e as Map)['rd']}'));
    expect(n, greaterThan(200));
  });
}
