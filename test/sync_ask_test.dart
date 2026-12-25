import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/screens/profile_screen.dart';
import 'package:hungarian_universe/screens/sync_screen.dart';
import 'package:hungarian_universe/services/content_sync.dart';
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
    final old = HttpOverrides.current;
    late HttpServer server;
    await t.runAsync(() async {
      HttpOverrides.global = null;
      server = await HttpServer.bind('127.0.0.1', 0);
      server.listen((r) async {
        final path = r.uri.path;
        if (path.endsWith('manifest')) {
          final words = path == '/art/hu/manifest';
          r.response.write(json.encode({'items': [if (words) for (var i = 0; i < 40; i++) {'key_512': 'w/$i.webp?v=1'}]}));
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
      for (var i = 0; i < 100 && !done(); i++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 400));
      }
    }

    expect(await t.runAsync(sync.init), isTrue, reason: '처음에는 묻는 화면을 띄운다');
    await t.pumpWidget(const MaterialApp(home: SyncScreen(next: Text('HOME'))));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    expect(find.text('지금 받기'), findsOneWidget);
    expect(find.text('그림 40장 · 약 2MB'), findsOneWidget);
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

    // 프로필 · 설정에서 이어 받기
    t.view.physicalSize = const Size(1200, 6000);
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(key: ValueKey('p'), home: ProfileScreen()));
    await t.pump();
    await t.tap(find.text('그림 내려받기'));
    await t.pumpAndSettle();
    expect(pics, stopped);
    await t.tap(find.text('지금 받기'));
    await t.pump();
    await settle(() => sync.estimate.$1 == 0 && find.byType(SyncScreen).evaluate().isEmpty);
    expect(find.byType(SyncScreen), findsNothing, reason: '다 받으면 닫힌다');
    expect(sync.estimate, (0, 0));
    expect(pics, 40, reason: '이미 받은 것은 다시 받지 않는다');
    expect(find.text('그림 내려받기'), findsNothing);
    await t.runAsync(() => server.close(force: true));
  });
}
