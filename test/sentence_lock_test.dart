// 문장이 나오는 화면의 잠금(12-29) — 이용권이 없으면 잠긴 회화의 문장이 보이지 않는다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/data/purchase.dart';
import 'package:hungarian_universe/screens/grammar_lesson_screen.dart';
import 'package:hungarian_universe/screens/suffix_map_screen.dart';
import 'package:hungarian_universe/services/chunk_index_service.dart';
import 'package:hungarian_universe/services/curriculum_service.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';
import 'package:hungarian_universe/services/hu_suffix.dart';
import 'package:hungarian_universe/services/learner_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await DialogueService.instance.ensureLoaded();
  });
  tearDown(() => Purchase.owned.value = const {});

  /// 첫 묶음 첫 접미사가 나온 문장 수(화면과 따로 셈).
  int using(HuSuffix s, Iterable<Dialogue> ds) => [
        for (final d in ds)
          for (final t in d.turns)
            if (RegExp(r'[A-Za-zÀ-ÿŐőŰű]+').allMatches(LearnerPrefs.fill(t.tl)).any((m) => HuSuffixes.split(m.group(0)!)?.$2.back == s.back)) t,
      ].length;

  Future<int> shown(WidgetTester t) async {
    await t.runAsync(() async {
      await t.pumpWidget(MaterialApp(home: SuffixMapScreen(key: UniqueKey())));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await t.pump();
    final s = t.widgetList<Text>(find.byType(Text)).map((x) => RegExp(r'^회화 문장 (\d+)개$').firstMatch(x.data ?? '')).nonNulls.first;
    return int.parse(s[1]!);
  }

  testWidgets('접미사 지도 — 이용권이 없으면 열린 편의 문장만, 있으면 모두', (t) async {
    final all = DialogueService.instance.all;
    final s = HuSuffixes.list.firstWhere((x) => x.group == HuSuffixes.groups.first);
    final open = using(s, all.where(CurriculumService.dialogueFree));
    expect(open, inExclusiveRange(0, using(s, all)));
    expect(await shown(t), open);
    Purchase.owned.value = {'lang_hu_life': 0};
    expect(await shown(t), using(s, all));
  });

  test('문장 카드·청크 검색·말하기가 읽는 DB 의 회화는 무료 이야기(L1)뿐이다', () {
    // SeedLoader 는 L1·L2·L3.json 만 넣는다. L2·L3 를 넣거나 L1 에 유료 편을 넣게 되면 세 화면에 잠금 판정부터 붙일 것.
    for (final lv in ['L2', 'L3']) {
      expect(File('assets/data/dialogues/$lv.json').existsSync(), isFalse, reason: lv);
    }
    final eps = (json.decode(File('assets/data/dialogues/L1.json').readAsStringSync()) as Map)['episodes'] as List;
    expect([for (final e in eps) (e as Map)['id']], ['ep1', 'ep2', 'ep3', 'ep4', 'ep5']);
  });

  test('청크 검색의 문법 예문 — 무료 스텝까지만, 이용권이 있으면 모두', () {
    final all = [for (var i = 1; i <= 4; i++) GrammarLesson(i, '$i', '', const [], const [])];
    final free = CurriculumService.instance.freeSteps;
    expect(free, lessThan(all.length));
    expect([for (final l in ChunkIndexService.openLessons(all)) l.number], [for (var i = 1; i <= free; i++) i]);
    Purchase.owned.value = {'lang_hu_life': 0};
    expect(ChunkIndexService.openLessons(all).length, all.length);
  });

  test('홈·회화 카드 — 마지막으로 연 편이 잠겨 있으면 열린 편을 보인다', () {
    final all = DialogueService.instance.all;
    final paid = all.firstWhere((d) => !CurriculumService.dialogueFree(d));
    final free = all.lastWhere(CurriculumService.dialogueFree);
    expect(CurriculumService.cardDialogue(all, free.id), free);
    expect(CurriculumService.dialogueFree(CurriculumService.cardDialogue(all, paid.id)!), isTrue);
    expect(CurriculumService.dialogueFree(CurriculumService.cardDialogue(all, null)!), isTrue);
    Purchase.owned.value = {'lang_hu_life': 0};
    expect(CurriculumService.cardDialogue(all, paid.id), paid);
  });
}
