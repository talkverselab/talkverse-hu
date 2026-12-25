// 아이패드 두 화면 + 만화책 읽기형 회화 확인용 스크린샷 흐름 — 2026-11-02(일본어앱→인도네시아어앱 dialogue_pane_test 를 옮김).
// 실행: python3 tools/pane_shots.py <아이패드 UDID> <출력폴더> integration_test/dialogue_pane_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/screens/starting_screen.dart';
import 'package:hungarian_universe/core/l10n.dart';
import 'package:hungarian_universe/data/db/app_database.dart';
import 'package:hungarian_universe/data/db/seed_loader.dart';
import 'package:hungarian_universe/embed.dart';
import 'package:hungarian_universe/services/achievement_service.dart';
import 'package:hungarian_universe/services/hu_suffix.dart';
import 'package:hungarian_universe/services/ko_reading.dart';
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
    await wait(t, 2000);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 3000);
  }

  Finder rail(String label) => find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

  testWidgets('dialogue pane', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    await embedInit(standalone: true);
    await t.pumpWidget(embedApp());
    for (var i = 0; i < 40 && find.byType(StartingScreen).evaluate().isNotEmpty; i++) {
      await wait(t, 500); // 시작 화면이 지나갈 때까지
    }
    await wait(t, 1500);
    if (find.text('나중에').evaluate().isNotEmpty) await t.tap(find.text('나중에').first); // 그림 내려받기를 묻는 화면이면 건너뛰기
    await wait(t, 1500);
    await shot(t, '01_home_wide');

    await t.tap(find.text('회화').at(1)); // 묶음 제목 다음이 홈 메뉴 타일 — → 오른쪽 칸에 회화 홈
    await wait(t, 2500);
    await shot(t, '02_dialogue_home_right');

    await t.tap(find.text('사랑').first);
    await wait(t, 1200);
    await shot(t, '03_topic_list');

    await t.tap(find.text('첫 인사').first);
    await wait(t, 1500);
    await shot(t, '04_reader');

    await t.tap(find.text('재생').first);
    await wait(t, 6000);
    await shot(t, '05_reader_playing');

    await t.tap(find.byTooltip('그림 카드(글자 없이)'));
    await wait(t, 1500);
    await shot(t, '06_card_front');
    await t.tap(find.text('탭해서 확인'));
    await wait(t, 800);
    await shot(t, '07_card_back');
    await t.pageBack();
    await wait(t, 1200);

    await t.tap(rail('진행'));
    await wait(t, 1500);
    await shot(t, '08_progress_achievements');

    await t.tap(rail('프로필'));
    await wait(t, 1500);
    await shot(t, '09_profile');

    // 헝가리어 강점 칸(UX 시안 01): 접미사 지도 → 묶음 하나의 회화 문장
    await t.tap(rail('홈'));
    await wait(t, 1000);
    await t.scrollUntilVisible(find.text('Ragok').first, 200, scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Ragok').first); // 홈 「접미사」 타일(부제 Ragok)
    await wait(t, 2000);
    await shot(t, '10_suffix_map');
    await t.tap(find.text('~안에서부터(~에서)').first);
    await wait(t, 1200);
    await shot(t, '11_suffix_uses');
  });
}
