import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/embed.dart';
import 'package:hungarian_universe/screens/starting_screen.dart';
import 'package:hungarian_universe/screens/ui_lang_select_screen.dart';
import 'package:hungarian_universe/services/script_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 답이 오지 않는 인터넷 — 모든 요청이 영영 기다린다.
class _DeadNet extends HttpOverrides {
  static int asked = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _DeadClient();
}

class _DeadClient implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    _DeadNet.asked++;
    return Completer<HttpClientRequest>().future;
  }

  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// 켤 때 할 일(서버 확인·낱말 채우기)이 끝나지 않아도 첫 화면은 바로 그려지고, 끝나면 다음 화면으로 넘어간다(uk 12-25 20:45).
void main() {
  testWidgets('시작 화면은 아무 준비 없이 그려진다', (t) async {
    await t.pumpWidget(const StartingScreen());
    expect(find.text('Magyar'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('시작 일이 끝나기 전에는 시작 화면, 끝나면 다음 화면', (t) async {
    UiLang.chosen = false; // 첫 실행
    final st = ValueNotifier<bool?>(null);
    await t.pumpWidget(HungarianUniverseApp(startup: st));
    expect(find.byType(StartingScreen), findsOneWidget);
    expect(find.byType(UiLangSelectScreen), findsNothing);
    st.value = false;
    await t.pump();
    expect(find.byType(StartingScreen), findsNothing);
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
  });

  test('서버 원고는 3초까지만 기다린다', () => expect(ScriptSync.startupWait, const Duration(seconds: 3)));

  testWidgets('통합 앱(embedded): 인터넷이 답하지 않아도 embedInit 은 바로 끝나고, 시작 화면을 거쳐 앱이 열린다', (t) async {
    final dir = Directory.systemTemp.createTempSync('startup_gate');
    final msg = t.binding.defaultBinaryMessenger;
    msg.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    // 이 패키지의 시험 묶음에는 `packages/hungarian_universe/` 이름이 없으니, 통합 앱처럼 그 이름으로 물으면 저장소 파일을 준다.
    final prefixed = <String>{};
    msg.setMockMessageHandler('flutter/assets', (m) async {
      final key = Uri.decodeFull(utf8.decode(m!.buffer.asUint8List(m.offsetInBytes, m.lengthInBytes)));
      const pkg = 'packages/hungarian_universe/';
      if (key.startsWith(pkg)) prefixed.add(key);
      final f = File(key.startsWith(pkg) ? key.substring(pkg.length) : 'build/unit_test_assets/$key');
      return f.existsSync() ? ByteData.sublistView(f.readAsBytesSync()) : null;
    });
    SharedPreferences.setMockInitialValues({});
    final old = HttpOverrides.current;
    HttpOverrides.global = _DeadNet();
    addTearDown(() => HttpOverrides.global = old);

    await t.runAsync(() async {
      final w = Stopwatch()..start();
      await embedInit(); // 통합 앱이 부르는 꼴
      expect(w.elapsed, lessThan(const Duration(seconds: 3)), reason: '서버를 기다리지 않는다');
    });
    expect(embedded, isTrue);
    UiLang.chosen = false;
    await t.pumpWidget(embedApp(onSwitchLanguage: () {}));
    expect(find.byType(StartingScreen), findsOneWidget);

    // 서버 원고 3초·그림 목록 8초 제한이 지나면 인터넷 없이도 열린다
    final w = Stopwatch()..start();
    while (find.byType(StartingScreen).evaluate().isNotEmpty && w.elapsed < const Duration(seconds: 20)) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    expect(find.byType(UiLangSelectScreen), findsOneWidget);
    expect(_DeadNet.asked, greaterThan(0));
    expect(prefixed, isNotEmpty);
    // 뒤에서 한 자료 저장(옛 회화 줄)도 끝나 있다
    final n = await t.runAsync(() async => (await appDb.select(appDb.turns).get()).length);
    expect(n, greaterThan(0));
    await t.runAsync(() => appDb.close());
    await t.pumpWidget(const SizedBox());
  });
}
