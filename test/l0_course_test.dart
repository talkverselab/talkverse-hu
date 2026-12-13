import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/prefs.dart';
import 'package:hungarian_universe/screens/l0_course_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 토크버스 커리큘럼 L0 — 상황 묶음(동네 지도), 둘째 묶음부터 누적 복습, 달성률·칭찬.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final raw = L0Data.parse(File(L0Data.asset).readAsStringSync());
  final table = L0Data.parseBundles(File('assets/data/${L0Data.bundlePath}').readAsStringSync());
  final all = L0Data.arrange(raw, table);

  test('문장 자료: 번호가 겹치지 않고 헝가리어·독음·뜻이 모두 있음, 상황 묶음이 문장을 빠짐없이 덮음', () {
    expect(all.length, raw.length);
    expect({for (final x in all) x.id}.length, all.length);
    expect(all.where((x) => x.hu.isEmpty || x.rd.isEmpty || x.ko.isEmpty), isEmpty);
    expect(L0Data.dayCount(all), table.length);
    expect({for (final b in table) ...b.ids}, {for (final x in raw) x.id});
    expect(L0Data.bundles.every((b) => b.ids.length >= 8 && b.ids.length <= 16 && b.title.isNotEmpty), isTrue);
    expect(L0Data.newOf(all, 1).length, table.first.ids.length);
    expect(L0Data.reviewOf(all, 1), isEmpty);
    expect(L0Data.reviewOf(all, 3).length, table[0].ids.length + table[1].ids.length);
  });

  test('지도 장소: 묶음의 place 가 모두 map_places.json 에 있고 그림 위 자리가 있음', () {
    final places = (jsonDecode(File('assets/data/map_places.json').readAsStringSync())['places'] as List).cast<Map>();
    final ids = {for (final p in places) p['id']};
    expect(table.every((b) => ids.contains(b.place)), isTrue);
    expect(places.every((p) => p['ix'] is num && p['iy'] is num), isTrue);
    expect(File('assets/images/map/l0_town.jpg').existsSync(), isTrue);
  });


  test('달성률·칭찬', () async {
    final prev = L0Data.reviewOf(all, 2);
    expect(L0Data.rate({prev[0].id, prev[1].id}, prev), (200 / prev.length).round());
    expect(L0Cheer.rate(0, 9), isNull);
    expect(L0Cheer.rate(0, 10), contains('10% 달성'));
    expect(L0Cheer.rate(10, 15), isNull);
    expect(L0Cheer.gap(null, 1), contains('첫 복습'));
    expect(L0Cheer.gap(30, 1), contains('다시 돌아왔어요'));
    SharedPreferences.setMockInitialValues({'hu__migrated_v1': true});
    final d = DateTime(2026, 12, 2);
    expect(await L0Cheer.record(10, now: d), hasLength(2));
    expect((await L0Cheer.record(12, now: d.add(const Duration(days: 1)))).single, contains('2일째 매일'));
    expect(await L0Cheer.streak(), 2);
  });

  testWidgets('누적 복습 — 카드를 뒤집고 아는 문장만 체크, 달성률 보기', (t) async {
    SharedPreferences.setMockInitialValues({'hu__migrated_v1': true});
    await t.pumpWidget(MaterialApp(home: L0ReviewScreen(day: 2, items: all.take(2).toList())));
    expect(find.byKey(const ValueKey('l0-q-hu')), findsNothing);
    await t.tap(find.byKey(const ValueKey('l0-flashcard')));
    await t.pump();
    expect(find.byKey(const ValueKey('l0-q-hu')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-know')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pumpAndSettle();
    expect(find.text('2문장 중 1문장을 알아요'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect((await L0Progress.known()).length, 1);
    expect(await L0Progress.reviewed(), {L0Data.idOf(2)});
  });

  testWidgets('과정 첫 화면·하루 화면이 넘침 없이 열림(폭 360)', (t) async {
    SharedPreferences.setMockInitialValues({'hu__migrated_v1': true});
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    L0Data.setForTest(raw, table); // 원고 읽기(서버 원고·파일)는 화면 시험의 가짜 시간에서 멈추므로 읽어 둔 것을 끼운다
    await t.pumpWidget(const MaterialApp(home: L0CourseScreen()));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-map')), findsOneWidget);
    await t.scrollUntilVisible(find.byKey(const ValueKey('l0-day-1')), 300, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const ValueKey('l0-day-1')), findsOneWidget);
    await t.pumpWidget(const MaterialApp(home: L0DayScreen(day: 2)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('l0-review-box')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('옛 일차 기록 → 묶음 기록(한 번만)', () async {
    final p = await Prefs.getInstance(); // 앞 시험이 읽어 둔 Prefs 를 그대로 쓰므로 여기서 옛 기록을 적는다
    await p.setBool('l0_bundle_mig_v1', false);
    await p.setStringList('l0_bundle_seen_v1', []);
    await p.setStringList('l0_bundle_rev_v1', []);
    await p.setStringList('l0_days_v1', [for (var d = 1; d <= 15; d++) '$d']);
    await p.setStringList('l0_reviewed_v1', ['15']);
    await L0Progress.migrate(raw, L0Data.bundles);
    expect(await L0Progress.days(), contains(L0Data.bundles.first.id));
    expect(await L0Progress.reviewed(), contains(L0Data.bundles[1].id));
  });
}
