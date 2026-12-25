// 심사용 화면 찍기(uk 12-08 공지) — python3 tools/pane_shots.py <UDID> <폴더> integration_test/menu_shots_test.dart
// 한국어 화면으로 메뉴마다 한 장씩, 이어서 영어 화면으로 몇 장. 화면은 앱이 쓰는 화면 그대로 연다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/screens/starting_screen.dart';
import 'package:hungarian_universe/core/l10n.dart';
import 'package:hungarian_universe/embed.dart';
import 'package:hungarian_universe/screens/alphabet_screen.dart';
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

  testWidgets('menu shots', timeout: const Timeout(Duration(minutes: 25)), (t) async {
    await embedInit(standalone: true);
    // 새 설치 첫 실행처럼: 화면 언어를 고른 적 없는 상태로 시작(내려받기 → 화면 언어 → 홈)
    UiLang.code = 'ko';
    UiLang.chosen = false;
    await t.pumpWidget(embedApp());
    for (var i = 0; i < 40 && find.byType(StartingScreen).evaluate().isNotEmpty; i++) {
      await wait(t, 500); // 시작 화면이 지나갈 때까지
    }
    await wait(t, 1500);
    if (find.byType(MainScreen).evaluate().isEmpty && find.byType(UiLangSelectScreen).evaluate().isEmpty) await shot(t, '00a_first_run_download');
    var langShot = false;
    for (var i = 0; i < 90 && find.byType(MainScreen).evaluate().isEmpty; i++) {
      await wait(t, 1000);
      if (find.byType(UiLangSelectScreen).evaluate().isNotEmpty) {
        if (!langShot) {
          langShot = true;
          await shot(t, '00b_first_run_language');
          // 기기 언어와 같은 말(한국어)을 골라도 홈으로 넘어가는지(12-08 19:10 공지)
          await t.tap(find.text('한국어').first);
          await wait(t, 500);
        }
        await t.tap(find.textContaining('OK').first);
        await wait(t, 2000);
        continue;
      }
      for (final s in ['나중에', '건너뛰기', '시작하기']) {
        if (find.textContaining(s).evaluate().isNotEmpty) await t.tap(find.textContaining(s).first);
      }
    }
    // ignore: avoid_print
    print('MAIN:${find.byType(MainScreen).evaluate().length}');
    await wait(t, 3000);

    await shot(t, '01_home');
    await tab(t, '02_tab_study', '학습');
    await tab(t, '03_tab_progress', '진행');
    await tab(t, '04_tab_profile', '프로필');
    await tab(t, '01b_home_again', '홈');
    await open(t, '05_l0_sentences', const L0CourseScreen());
    await open(t, '06_dialogue_list', const DialogueHomeScreen());
    await episode(t, '07_old_dialogue_with_picture', 'r1_friends_a1');
    await episode(t, '08_new_dialogue_1203', 'l1_chat_01');
    await open(t, '09_word_list_cliff', const WordFreqScreen());
    await open(t, '10_word_cards', const WordFlashcardScreen());
    await open(t, '11_word_quiz', const WordQuizHomeScreen());
    await open(t, '12_alphabet_pronunciation', const AlphabetScreen());
    await open(t, '13_language_sense', const SenseCourseScreen());
    await open(t, '14_grammar', const GrammarHubScreen());
    await open(t, '15_suffix_map_hu_only', const SuffixMapScreen());
    await open(t, '17_profile_settings', const ProfileScreen());
    await open(t, '18_ui_language_select', const UiLangSelectScreen());
    await paywallFromProfile(t, '19_paywall_from_profile');
    await episode(t, '20_locked_dialogue_tap', 'r2_culture_b1');
    await open(t, '21_login', const LoginScreen());

    await UiLang.set('en');
    await wait(t, 4000);
    await home(t);
    await shot(t, '22_home');
    await open(t, '23_dialogue_list', const DialogueHomeScreen());
    await episode(t, '24_old_dialogue_with_picture', 'r1_friends_a1');
    await episode(t, '25_new_dialogue_1203', 'l1_chat_01');
    await open(t, '26_word_list_cliff', const WordFreqScreen());
    await open(t, '27_word_cards', const WordFlashcardScreen());
    await paywallFromProfile(t, '28_paywall_from_profile');
    await episode(t, '29_locked_dialogue_tap', 'r2_culture_b1');
    await UiLang.set('ko');
    expect(true, isTrue);
  });
}
