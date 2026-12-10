// 영어 화면 네 곳 확인(uk 12-10 EN_SCREEN_CHECK) — python3 tools/pane_shots.py <UDID> <폴더> integration_test/en_check_test.dart
// 심사용 화면 찍기(uk 12-08 공지) — python3 tools/pane_shots.py <UDID> <폴더> integration_test/menu_shots_test.dart
// 한국어 화면으로 메뉴마다 한 장씩, 이어서 영어 화면으로 몇 장. 화면은 앱이 쓰는 화면 그대로 연다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/l10n.dart';
import 'package:hungarian_universe/embed.dart';
import 'package:hungarian_universe/screens/alphabet_screen.dart';
import 'package:hungarian_universe/screens/curriculum_screen.dart';
import 'package:hungarian_universe/services/hu_alphabet.dart';
import 'package:hungarian_universe/widgets/letter_sound_sheet.dart';
import 'package:hungarian_universe/screens/dialogue_screen.dart';
import 'package:hungarian_universe/screens/grammar_lesson_screen.dart';
import 'package:hungarian_universe/screens/l0_course_screen.dart';
import 'package:hungarian_universe/screens/login_screen.dart';
import 'package:hungarian_universe/screens/main_screen.dart';
import 'package:hungarian_universe/screens/profile_screen.dart';
import 'package:hungarian_universe/screens/sense_course_screen.dart';
import 'package:hungarian_universe/screens/suffix_map_screen.dart';
import 'package:hungarian_universe/screens/ui_lang_select_screen.dart';
import 'package:hungarian_universe/screens/word_flashcard_screen.dart';
import 'package:hungarian_universe/screens/word_freq_screen.dart';
import 'package:hungarian_universe/screens/word_quiz_screen.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';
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
    await wait(t, 2500);
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);
  BuildContext ctx(WidgetTester t) => nav(t).overlay!.context;
  Future<void> home(WidgetTester t) async {
    nav(t).popUntil((r) => r.isFirst);
    await wait(t, 1200);
  }

  Future<void> open(WidgetTester t, String name, Widget w) async {
    try {
      nav(t).push(MaterialPageRoute(builder: (_) => w));
      await wait(t, 2500);
      for (var i = 0; i < 15 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
        await wait(t, 1000);
      }
      await shot(t, name);
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
    await home(t);
  }

  Future<void> sheetBottom(WidgetTester t, String name) async {
    try {
      await t.drag(find.byType(SingleChildScrollView).last, const Offset(0, -1400));
      await wait(t, 1200);
      await shot(t, name);
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  /// 프로필 → 「이용권」 줄을 눌러 여는 길
  Future<void> paywallFromProfile(WidgetTester t, String name) async {
    try {
      nav(t).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
      await wait(t, 2500);
      await t.tap(find.text(tr('이용권')).first);
      await wait(t, 3000);
      await shot(t, name);
      await sheetBottom(t, '${name}_bottom');
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
    await home(t);
  }

  Future<void> tab(WidgetTester t, String name, String label) async {
    try {
      await t.tap(find.text(tr(label)).last);
      await wait(t, 2000);
      await shot(t, name);
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  Future<void> episode(WidgetTester t, String name, String id) async {
    try {
      await DialogueService.instance.ensureLoaded();
      final d = DialogueService.instance.byId(id)!;
      openDialogue(ctx(t), d).ignore();
      await wait(t, 4000);
      await shot(t, name);
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
    await home(t);
  }

  Future<void> push(WidgetTester t, Widget w) async {
    nav(t).push(MaterialPageRoute(builder: (_) => w));
    await wait(t, 3000);
    for (var i = 0; i < 15 && find.byType(CircularProgressIndicator).evaluate().isNotEmpty; i++) {
      await wait(t, 1000);
    }
  }

  Future<void> safe(String name, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  testWidgets('en check', timeout: const Timeout(Duration(minutes: 15)), (t) async {
    await embedInit(standalone: true);
    await UiLang.set('en');
    await t.pumpWidget(embedApp());
    for (var i = 0; i < 60 && find.byType(MainScreen).evaluate().isEmpty; i++) {
      await wait(t, 1000);
      for (final s in ['Later', 'Skip', 'Start', '나중에']) {
        if (find.textContaining(s).evaluate().isNotEmpty) await t.tap(find.textContaining(s).first);
      }
      if (find.byType(UiLangSelectScreen).evaluate().isNotEmpty) await t.tap(find.textContaining('OK').first);
    }
    await wait(t, 6000); // 뜻풀이 묶음 받기

    await safe('e1', () async {
      await push(t, const SenseCourseScreen());
      await shot(t, 'e1_sense_list');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await wait(t, 1000);
      await shot(t, 'e1b_sense_list_scrolled');
    });
    await home(t);
    await safe('e2', () async {
      await push(t, const SenseLessonScreen(index: 0));
      await shot(t, 'e2_sense_lesson');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -900));
      await wait(t, 1000);
      await shot(t, 'e2b_sense_lesson_scrolled');
    });
    await home(t);
    await safe('e3', () async {
      await push(t, const SuffixMapScreen());
      await shot(t, 'e3_suffix_map');
      await t.tap(find.byType(ListTile).first);
      await wait(t, 2000);
      await shot(t, 'e3b_suffix_item');
    });
    await home(t);
    await safe('e4', () async {
      await push(t, const CurriculumScreen());
      await shot(t, 'e4_curriculum');
    });
    await home(t);
    await safe('e5', () async {
      await push(t, const AlphabetScreen());
      await shot(t, 'e5_alphabet');
      showLetterSoundSheet(ctx(t), huLetters.first, Colors.indigo).ignore();
      await wait(t, 2500);
      await shot(t, 'e5b_letter_sheet');
    });
    await home(t);
    await UiLang.set('ko');
    expect(true, isTrue);
  });
}
