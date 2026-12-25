import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'services/usage.dart';

import 'core/display_feature_inset.dart';
import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/purchase.dart';
import 'screens/l0_course_screen.dart' show L0Data;
import 'screens/l0_map.dart' show L0Place;
import 'screens/main_screen.dart';
import 'screens/ui_lang_select_screen.dart';
import 'screens/sense_course_screen.dart' show SenseCourse;
import 'screens/starting_screen.dart';
import 'screens/sync_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/hu_suffix.dart';
import 'services/ko_reading.dart';
import 'services/script_sync.dart';
import 'services/learner_prefs.dart';

export 'core/embed_env.dart' show embedded;
export 'services/usage.dart' show appVersionLabel;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09 uk `~/talkverse/talkverse-app/EMBED_GUIDE.md`(일본어앱 lib/embed.dart 와 같은 구조).
/// 단독 앱 `main()` 도 이 두 함수를 쓴다: `await embedInit(standalone: true)` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit()` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.

late final AppDatabase appDb;
bool _inited = false;

/// 켤 때 할 일의 결과 — null 이면 아직 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지.
ValueNotifier<bool?> _startup = ValueNotifier(null);

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 초기화(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
/// 기기에서 읽는 것만 기다리고, 오래 걸리는 일은 [_startupWork] 로 뒤에서 한다 — 그동안 embedApp 은 시작 화면을 보인다.
Future<void> embedInit({bool standalone = false}) async {
  if (_inited) return;
  _inited = true;
  embedded = !standalone;
  WidgetsFlutterBinding.ensureInitialized();
  appDb = AppDatabase();
  await KoReadingPrefs.load();
  await UiLang.init(); // 화면 언어(설명 언어) 22개 — 번역 묶음은 서버 원고로도 받는다
  await LearnerPrefs.load();
  await HuSuffixes.load();
  await AchievementService.instance.load();
  // Talkverse ID(선택) — 저장된 로그인을 띄우고 뒤에서 토큰 갱신(기다리지 않음). 통합 앱이면 결제 스트림은 공용 결제가 넘겨준다.
  Account.load();
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  Purchase.ownStream = standalone;
  // 가격표 = ~/talkverse/PRICING.md(사용자 확정 2026-11-09) — 앱 할인가(30%)·앱 정가.
  Purchase.configure('hu', const [
    Plan('lang_hu_1m', 1),
    Plan('lang_hu_3m', 3),
    Plan('lang_hu_1y', 12),
    Plan('lang_hu_life', 0),
    Plan('all_1y', 12, bundle: true),
    Plan('all_life', 0, bundle: true),
  ]);
  final startup = _startup = ValueNotifier<bool?>(null);
  _startupWork(appDb).then((v) => startup.value = v); // 기다리지 않는다 — 첫 화면을 먼저 그린다(uk 12-25 20:45)
}

/// 시간이 걸리는 시작 일(낱말 채우기·서버 원고·그림 목록) — 시작 화면을 띄운 채 셋을 함께 한다.
/// 하나가 실패해도 앱은 열린다. 돌려주는 값 = 내려받기 화면을 띄울지.
Future<bool> _startupWork(AppDatabase db) async {
  Future<void> seed() async {
    try {
      await SeedLoader(db).seedIfNeeded(); // 끝나야 번호를 적으므로 실패하면 다음에 켤 때 다시 한다
    } catch (e) {
      debugPrint('SeedLoader: $e');
    }
  }

  // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기(선택·「나중에」)와 따로(일본어앱 빌드 114, 2026-11-18 전달).
  // 느린 망에서는 startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록을 다시 읽는다).
  // 원고가 뒤늦게 들어와도 읽어 둔 언어감각·L0·지도를 버리고 번역 묶음을 다시 읽은 뒤, 열려 있는 목록에 알린다(uk 12-25 ⑤).
  ScriptSync.onChanged = () {
    SenseCourse.clear();
    L0Data.clear();
    L0Place.clear();
    return UiLang.reload();
  };
  Future<void> script() async {
    try {
      await ScriptSync.instance.refresh().timeout(ScriptSync.startupWait);
    } catch (_) {}
  }

  // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(2026-11-04)
  // 그림 목록 확인도 시간 제한·예외 잡기 — 넘거나 실패하면 바로 앱을 열고 뒤에서 마저(외부 리뷰 12-13)
  Future<bool> art() async {
    try {
      final v = WidgetsBinding.instance.platformDispatcher.views.first;
      final wide = v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
      return await ContentSync.instance.init(large: wide).timeout(const Duration(seconds: 8), onTimeout: () => false);
    } catch (_) {
      return false;
    }
  }

  final (_, _, syncFirst) = await (seed(), script(), art()).wait;
  return syncFirst;
}

/// runApp 에 넘기는 위젯. [onSwitchLanguage] 가 있으면 프로필 설정 맨 위에 「다른 언어 배우기」.
/// [onOrientation] = 단독 앱이 화면 방향을 다시 계산할 때(통합 앱은 넘기지 않는다).
Widget embedApp({VoidCallback? onSwitchLanguage, void Function(double shortest)? onOrientation}) {
  switchLanguage = onSwitchLanguage;
  return HungarianUniverseApp(startup: _startup, onOrientation: onOrientation);
}

class HungarianUniverseApp extends StatelessWidget {
  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면, true = 내려받기 화면부터).
  final ValueListenable<bool?> startup;
  final void Function(double shortest)? onOrientation;
  const HungarianUniverseApp({super.key, required this.startup, this.onOrientation});

  @override
  Widget build(BuildContext context) {
    // 표시 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감).
    return ValueListenableBuilder<String>(
      valueListenable: UiLang.notifier,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey('app-$lang'),
        title: tr('헝가리어유니버스'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        // 아이폰 Dynamic Type·갤럭시 글자 크기 설정이 커도 타일이 깨지지 않게 1.2배까지만
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          if (onOrientation != null) WidgetsBinding.instance.addPostFrameCallback((_) => onOrientation!(mq.size.shortestSide));
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2)),
            child: DisplayFeatureInset(child: child ?? const SizedBox.shrink()), // 두 화면 기기 좌우 시스템 여백·경첩 비키기(외부 리뷰 12-13, vi 와 같은 틀)
          );
        },
        // 처음이면 화면 언어부터 고른다(43개국 출시, 2026-12-03) → 홈
        home: ValueListenableBuilder<bool?>(
          valueListenable: startup,
          builder: (_, sync, _) => switch (sync) {
            null => const StartingScreen(),
            true when !SyncScreen.passed => const SyncScreen(next: _FirstLang()),
            _ => const _FirstLang(),
          },
        ),
      ),
    );
  }
}

/// 처음 켰을 때 화면 언어를 한 번 고르게 하고 홈으로 넘긴다. 고른 적이 있으면 바로 홈.
class _FirstLang extends StatefulWidget {
  const _FirstLang();

  @override
  State<_FirstLang> createState() => _FirstLangState();
}

class _FirstLangState extends State<_FirstLang> {
  @override
  Widget build(BuildContext context) =>
      UiLang.chosen ? const MainScreen() : UiLangSelectScreen(onDone: () => setState(() {}));
}
