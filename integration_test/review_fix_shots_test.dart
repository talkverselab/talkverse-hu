// 외부 리뷰 12-13 확인 컷 — 결제창(닫기 X·실제 잠금대로 혜택)·L0 동네 지도, 영어 화면.
// flutter test integration_test/review_fix_shots_test.dart -d <UDID>  (Flutter 3.50 은 SHOT: 줄을 기기 로그로 읽는다 — tools/pane_shots.py)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/l10n.dart';
import 'package:hungarian_universe/embed.dart';
import 'package:hungarian_universe/screens/l0_course_screen.dart';
import 'package:hungarian_universe/screens/main_screen.dart';
import 'package:hungarian_universe/screens/paywall_screen.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 2500);
    // ignore: avoid_print
    print('SHOT:${name}_${UiLang.code}');
    debugPrint('SHOT:${name}_${UiLang.code}');
    await wait(t, 2500);
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);

  testWidgets('review fix shots', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    await embedInit(standalone: true);
    await UiLang.set('en');
    await t.pumpWidget(embedApp());
    for (var i = 0; i < 60 && find.byType(MainScreen).evaluate().isEmpty; i++) {
      await wait(t, 1000);
      for (final s in ['Later', 'Skip', 'Start']) {
        if (find.textContaining(s).evaluate().isNotEmpty) await t.tap(find.textContaining(s).first);
      }
      if (find.textContaining('OK').evaluate().isNotEmpty) await t.tap(find.textContaining('OK').first);
    }
    await wait(t, 4000);
    nav(t).push(MaterialPageRoute(builder: (_) => const L0CourseScreen()));
    await wait(t, 3000);
    await shot(t, 'r1_l0_map');
    nav(t).popUntil((r) => r.isFirst);
    await wait(t, 1000);
    nav(t).push(MaterialPageRoute(builder: (_) => const Scaffold(body: PaywallScreen())));
    await wait(t, 3000);
    await shot(t, 'r2_paywall');
    await UiLang.set('ko');
    expect(true, isTrue);
  });
}
