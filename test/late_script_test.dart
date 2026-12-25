import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/screens/dialogue_screen.dart';
import 'package:hungarian_universe/screens/grammar_lesson_screen.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';
import 'package:hungarian_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서버 원고가 앱을 연 뒤에 늦게 와도, 열려 있는 목록에 바로 보인다(uk 12-25 ⑤, 본보기 pl 152c166).
void main() {
  testWidgets('늦게 온 새 편·새 문법 제목이 열려 있는 목록에 나타난다', (t) async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('late_script');
    addTearDown(() => dir.deleteSync(recursive: true));
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);

    Map<String, dynamic> read(String p) => json.decode(File('assets/data/$p').readAsStringSync()) as Map<String, dynamic>;
    final dlg = read('dialogues/R1/friends/tv_01.json')
      ..['id'] = 'late_new'
      ..['title'] = 'LATE';
    final gram = read('grammar/lesson1.json')..['title'] = 'LATEGRAM';
    final bodies = {
      'dialogues/R1/friends/late_new.json': json.encode(dlg),
      'grammar/lesson1.json': json.encode(gram),
    };
    final gate = Completer<void>();
    ScriptSync.instance = ScriptSync.forTest(
      dir: dir,
      baseline: {'rev': 1, 'files': {'grammar/lesson1.json': 'old'}},
      fetch: (url) async {
        await gate.future;
        if (url.endsWith('/index.json')) {
          return json.encode({'rev': 2, 'files': {for (final e in bodies.entries) e.key: sha1.convert(utf8.encode(e.value)).toString().substring(0, 12)}});
        }
        return bodies.entries.firstWhere((e) => url.contains(e.key)).value;
      },
    );
    final svc = DialogueService.instance;
    await t.runAsync(svc.ensureLoaded);
    final topic = DialogueService.topicOf(dlg, 'friends');
    final before = svc.list(region: 'R1', topic: topic).length;
    expect(before, greaterThan(0));

    t.view.physicalSize = const Size(1600, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Row(children: [
        const Expanded(child: DialogueHomeScreen()),
        Expanded(child: DialogueListScreen(region: 'R1', topic: topic)),
        const Expanded(child: GrammarHubScreen()),
      ]),
    ));
    Future<void> settle(bool Function() ok) async {
      for (var i = 0; i < 60 && !ok(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump();
      }
    }

    await settle(() => find.byType(CircularProgressIndicator).evaluate().isEmpty);
    expect(find.textContaining('LATE'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    gate.complete();
    await settle(() => find.textContaining('LATEGRAM').evaluate().isNotEmpty && svc.revision.value > 0);
    await t.pump();
    expect(svc.list(region: 'R1', topic: topic).length, before + 1);
    expect(find.descendant(of: find.byType(DialogueListScreen), matching: find.textContaining('LATE')), findsWidgets);
    expect(find.textContaining('LATEGRAM'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
