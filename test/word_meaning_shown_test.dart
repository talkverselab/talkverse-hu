import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/embed_env.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';
import 'package:hungarian_universe/widgets/lemma_chips.dart';
import 'package:flutter/material.dart' show MaterialApp, Scaffold;
import 'package:shared_preferences/shared_preferences.dart';

/// 낱말 뜻이 화면에 나올 때 화면 문구 번역이 아니라 낱말 뜻 번역이 나오는가 — 모든 화면 언어(12-26, 「나」가 Me 로 나오던 것).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('word_meaning');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() => dir.deleteSync(recursive: true));

  dynamic read(String p) => json.decode(File(p).readAsStringSync());
  final ui = (read('data/i18n/ui_src.json')['s'] as List).toSet();
  final lex = (read('assets/data/vocab/lexicon_hu.json')['words'] as Map<String, dynamic>).map((k, v) => MapEntry(k, '${v['ko']}'));
  final words = <String>{
    ...lex.values,
    for (final f in ['cliff', 'conv'])
      for (final w in read('assets/data/freq/${f}_words_hu.json')['words'] as List) '${w['ko']}',
    for (final th in read('assets/data/vocab/travel_words.json')['themes'] as List)
      for (final s in th['sections'] as List)
        for (final w in s['words'] as List) '${w['ko']}',
  };
  // tools/i18n/pack_content.py 와 같은 규칙: 화면 문구와 겹치는 낱말 뜻은 c 칸에
  Map<String, String> source(String c) => {
        for (final f in Directory('data/i18n/content_tr/$c').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
          for (final e in (read(f.path) as Map<String, dynamic>).entries) e.key: '${e.value}',
      };
  Future<Map<String, String>> use(String c) async {
    final all = source(c);
    File('${dir.path}/${storePrefix}i18n_content_$c.json').writeAsStringSync(json.encode({
      's': {for (final e in all.entries) if (!ui.contains(e.key)) e.key: e.value},
      't': [],
      'c': {for (final e in all.entries) if (ui.contains(e.key) && words.contains(e.key)) e.key: e.value},
    }));
    SharedPreferences.setMockInitialValues({'${storePrefix}ui_lang': c});
    await UiLang.init();
    return all;
  }

  test('모든 화면 언어에서 낱말 뜻 번역이 그대로 나온다', () async {
    for (final l in UiLang.langs.skip(1)) {
      final all = await use(l.$1);
      for (final ko in words) {
        final want = all[ko];
        expect(want, isNotNull, reason: '${l.$1} $ko 번역 없음');
        expect(UiLang.trWord(ko), want, reason: '${l.$1} $ko');
        expect(UiLang.tr(UiLang.trWord(ko)), want, reason: '${l.$1} $ko — Text 가 한 번 더 찾아도 그대로');
        expect(shortGloss(want!), isNotEmpty, reason: '${l.$1} $ko');
      }
    }
  });

  testWidgets('회화 낱말 칩 — én 은 화면 문구 「나」(Me)가 아니라 낱말 뜻', (t) async {
    final all = (await t.runAsync(() => use('en')))!;
    final ui = read('assets/data/i18n/en.json')['s'] as Map;
    expect(all['나'], isNot(ui['나']));
    final turn = DialogueTurn.fromL1({'num': 1, 'speaker': 'A', 'hu': 'Én jövök.', 'ko': '내가 갈게.', 'lemmas': [['Én', 'én', '엔']]});
    await t.runAsync(() async {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: LemmaChips(turn: turn))));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump();
    expect(find.text(shortGloss(all['나']!)), findsOneWidget);
  });

  test('칩의 짧은 뜻', () {
    expect(shortGloss('(시간이) 지나다, 가득 차다'), '(시간이) 지나다');
    expect(shortGloss('채우다, (시간을) 보내다'), '채우다');
    expect(shortGloss('満たす・(時を)過ごす'), '満たす');
    expect(shortGloss('나'), '나');
  });

  test('회화 칩의 낱말은 그 문장에 있다', () {
    final word = RegExp(r"[A-Za-zÀ-ÿŐőŰű]+");
    var n = 0;
    void walk(dynamic o, String p) {
      if (o is Map) {
        for (final (k, s) in [('lemmas', o['hu'] ?? o['es']), ('lemmas_f', o['hu_f'] ?? o['hu'] ?? o['es'])]) {
          if (o[k] is! List || s is! String) continue;
          final have = {for (final m in word.allMatches(s)) m[0]!.toLowerCase()};
          for (final l in o[k] as List) {
            n++;
            expect(have, contains('${l[0]}'.toLowerCase()), reason: '$p $s');
          }
        }
        for (final v in o.values) {
          walk(v, p);
        }
      } else if (o is List) {
        for (final v in o) {
          walk(v, p);
        }
      }
    }

    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(read(f.path), f.path);
    }
    expect(n, greaterThan(7000));
  });
}
