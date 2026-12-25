import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/screens/profile_screen.dart';
import 'package:hungarian_universe/screens/sync_screen.dart';
import 'package:hungarian_universe/services/content_sync.dart';
import 'package:hungarian_universe/services/learner_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 그림 40장짜리 가짜 서버(진짜 소켓) — 그림을 몇 번 달라고 했는지 센다.
class _ToLocal extends HttpOverrides {
  _ToLocal(this.port);
  final int port;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _Client(super.createHttpClient(context), port);
}

class _Client implements HttpClient {
  _Client(this._c, this.port);
  final HttpClient _c;
  final int port;
  @override
  set connectionTimeout(Duration? d) => _c.connectionTimeout = d;
  @override
  Future<HttpClientRequest> getUrl(Uri u) => _c.getUrl(Uri.parse('http://127.0.0.1:$port${u.path}'));
  @override
  void close({bool force = false}) => _c.close(force: force);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// 묻기 전에는 받지 않고, 「나중에」는 멈추며, 설정에서 이어 받는다(uk 12-25).
void main() {
  testWidgets('묻기 → 나중에 → 다시 안 물음 → 설정에서 받기', (t) async {
    final dir = Directory.systemTemp.createTempSync('sync_ask');
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    SharedPreferences.setMockInitialValues({});
    UiLang.code = 'ko';
    var pics = 0;
    var withAudio = false;
    final old = HttpOverrides.current;
    late HttpServer server;
    await t.runAsync(() async {
      HttpOverrides.global = null;
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((r) async {
        final path = r.uri.path;
        if (path.endsWith('manifest')) {
          final words = path == '/art/hu/manifest';
          final audio = withAudio && path.contains('/audio/');
          r.response.write(json.encode({'items': [
            if (audio) for (final g in ['m', 'f']) {'episode': 'e', 'turn': 1, 'voice': g, 'text': 'Szia', 'key': 'audio/$g.mp3?v=1'},
            if (words) for (var i = 0; i < 40; i++) {'key_512': 'w/$i.webp?v=1'}]}));
        } else {
          pics++;
          await Future<void>.delayed(const Duration(milliseconds: 20));
          r.response.add([1, 2, 3]);
        }
        await r.response.close();
      });
    });
    HttpOverrides.global = _ToLocal(server.port);
    addTearDown(() => HttpOverrides.global = old);
    final sync = ContentSync.instance;
    Future<void> settle(bool Function() done) async {
      for (var i = 0; i < 600 && !done(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 400));
      }
    }

    expect(await t.runAsync(sync.init), isTrue, reason: '처음에는 묻는 화면을 띄운다');
    await t.pumpWidget(const MaterialApp(home: SyncScreen(next: Text('HOME'))));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.text('지금 받기'), findsOneWidget);
    expect(find.text('그림 40장 · 약 1MB'), findsOneWidget);
    expect(pics, 0, reason: '누르기 전에는 받지 않는다');

    // 받다가 그만두면 남은 것은 받지 않는다
    await t.tap(find.text('지금 받기'));
    await t.pump();
    await settle(() => pics >= 6);
    await t.tap(find.text('그만 받고 앱 열기'));
    await t.pump();
    await settle(() => !sync.progress.value.running && find.text('HOME').evaluate().isNotEmpty);
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    final stopped = pics;
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    expect(pics, stopped, reason: '정말 멈춘다');
    expect(pics, lessThan(40));

    expect(await t.runAsync(sync.init), isFalse, reason: '다음에 켤 때 다시 묻지 않는다');

    // 받기·멈춤을 빨리 번갈아 눌러도 마지막이 멈춤이면 받지 않는다
    await t.runAsync(() async {
      for (var i = 0; i < 3; i++) {
        sync.download().ignore();
        sync.cancel();
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await settle(() => !sync.progress.value.running); // 받던 여섯 장이 끝날 때까지(기계가 바쁘면 오래 걸린다)
    final again = pics;
    expect(again, lessThanOrEqualTo(stopped + 6), reason: '처음 누른 받기가 시작한 여섯 장까지만');
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    expect(pics, again);
    expect(sync.progress.value.running, isFalse);

    // 프로필 · 설정에서 이어 받기
    t.view.physicalSize = const Size(1200, 6000);
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(key: ValueKey('p'), home: ProfileScreen()));
    await t.pump();
    await t.tap(find.text('그림 내려받기'));
    await t.pumpAndSettle();
    expect(pics, again);
    // 받다가 뒤로 나갔다 바로 다시 열어 받아도 「받지 못했어요」가 나오지 않고 끝까지 받는다
    await t.tap(find.text('지금 받기'));
    await t.pump();
    await t.tap(find.byType(BackButton));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    await t.pumpAndSettle();
    expect(find.byType(SyncScreen), findsNothing);
    await t.tap(find.text('그림 내려받기'));
    await t.pumpAndSettle();
    await t.tap(find.text('지금 받기'));
    await t.pump();
    expect(find.text('다시 받기'), findsNothing);
    await settle(() => sync.estimate.$1 == 0 && find.byType(SyncScreen).evaluate().isEmpty);
    expect(find.byType(SyncScreen), findsNothing, reason: '다 받으면 닫힌다 (남은 ${sync.estimate}, 받는 중 ${sync.progress.value.running}, 요청 $pics)');
    expect(sync.estimate, (0, 0));
    expect(pics, 40, reason: '이미 받은 것은 다시 받지 않는다');
    expect(find.text('그림 내려받기'), findsNothing);

    // 음성이 생겨 다 받은 뒤 성별을 바꿔도 다시 묻지 않는다
    withAudio = true;
    LearnerPrefs.gender.value = 'male';
    await t.runAsync(() async {
      await sync.init(); // 새 음성 목록은 뒤에서 받아 다음 실행부터 받을 것에 든다
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    expect(await t.runAsync(sync.init), isTrue, reason: '새 음성이 생겼으니 묻는다');
    await t.runAsync(sync.download);
    expect(await t.runAsync(sync.init), isFalse);
    LearnerPrefs.gender.value = 'female';
    expect(await t.runAsync(sync.init), isFalse, reason: '성별만 바뀐 것은 새 판이 아니다');
    await t.runAsync(() => server.close(force: true));
  });
}
