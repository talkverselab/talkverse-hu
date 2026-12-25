import 'package:flutter/material.dart' hide Text;
import '../core/script_reload.dart';
import '../services/curriculum_service.dart';
import '../core/tr_text.dart';

import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../widgets/spanish_decor.dart';
import 'about_screen.dart';
import 'alphabet_screen.dart';
import 'curriculum_screen.dart';
import 'custom_script_screen.dart';
import 'sense_course_screen.dart';
import 'word_quiz_screen.dart';
import 'chunk_search_screen.dart';
import 'dialogue_screen.dart';
import '../services/dialogue_service.dart';
import 'grammar_lesson_screen.dart';
import 'l0_course_screen.dart';
import 'profile_screen.dart';
import 'sentence_flashcard_screen.dart';
import 'speaking_practice_screen.dart';
import 'suffix_map_screen.dart';
import 'progress_screen.dart';
import 'topic_vocab_screen.dart';
import 'word_flashcard_screen.dart';
import 'word_freq_screen.dart';
import '../core/l10n.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

  static const List<Widget> _screens = [
    HomeScreen(),
    DialogueHomeScreen(), // 회화 150편(R1~R3) — 옛 L1~L3 목록(ConversationScreen)은 5편·빈 급 「준비 중」이라 바꿈(2026-11-22 통합 앱 심사)
    ProgressScreen(),
    ProfileScreen(),
  ];

  static List<NavigationDestination> get _tabs => [
    NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: tr('홈')),
    NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: tr('학습')),
    NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: tr('진행')),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: tr('프로필')),
  ];

  final _pane = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(index: _index, children: _screens);
    // 폰(한 화면): 하단 탭 + 내용 전체 화면
    if (!isWide(context)) {
      return Scaffold(
        body: stack,
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: _tabs,
        ),
      );
    }
    // 넓은 화면(아이패드·태블릿·폴드 펼침): 레일 + 왼쪽 칸(탭 화면) | 오른쪽 칸(연 화면) — 일본어앱·인도네시아어앱 main_screen 과 같은 구조(2026-11-02).
    // 회화 재생·카드 같은 학습은 openFull 로 전체 화면.
    final w = MediaQuery.sizeOf(context).width;
    final left = (w * 0.34).clamp(300.0, 440.0);
    return Pane(
      navKey: _pane,
      child: NavigatorPopHandler(
        onPopWithResult: (_) => _pane.currentState?.maybePop(),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: w >= 900 ? NavigationRailLabelType.all : NavigationRailLabelType.selected,
                  backgroundColor: AppColors.washiDeep,
                  indicatorColor: AppColors.beni.withValues(alpha: 0.12),
                  selectedIconTheme: const IconThemeData(color: AppColors.beniDeep),
                  unselectedIconTheme: const IconThemeData(color: AppColors.muted),
                  selectedLabelTextStyle: const TextStyle(color: AppColors.beni, fontSize: 11, fontWeight: FontWeight.w600),
                  unselectedLabelTextStyle: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600),
                  destinations: [
                    for (final t in _tabs)
                      NavigationRailDestination(icon: t.icon, selectedIcon: t.selectedIcon, label: Text(t.label)),
                  ],
                  // 맨 아래 「앱 소개」 — 절벽구간 설명(2026-11-07)
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => _pane.currentState?.push(MaterialPageRoute(builder: (_) => const AboutScreen())),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.info_outline, color: AppColors.muted),
                              const SizedBox(height: 2),
                              Text(tr('앱 소개'), style: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                SizedBox(width: left, child: stack),
                const VerticalDivider(width: 1, thickness: 1, color: AppColors.line),
                Expanded(
                  child: ClipRect(
                    child: Navigator(
                      key: _pane,
                      onGenerateInitialRoutes: (_, _) => [MaterialPageRoute(builder: (_) => const _PanePlaceholder())],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 오른쪽 칸이 비어 있을 때.
class _PanePlaceholder extends StatelessWidget {
  const _PanePlaceholder();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const TileBadge(text: 'HU', size: 56, color: AppColors.magyar),
              const SizedBox(height: 14),
              Text(
                tr('왼쪽에서 고르면 여기에 열립니다 · 회화 재생·카드는 전체 화면'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cal,
      body: Stack(
        children: [
          const Positioned(top: 0, left: 0, right: 0, height: 260, child: MeshBackdrop()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Text(
                                'Szia!',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.tinta,
                                  letterSpacing: -1,
                                ),
                              ),
                              SizedBox(width: 6),
                              Text('👋', style: TextStyle(fontSize: 22)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            tr('오늘도 한 걸음 시작해요'),
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.tintaLight,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _HomeStreak(), // 실제 연속 일수(옛 고정값 1 — 외부 리뷰 12-13)
                    const SizedBox(width: 8),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.cal,
                        border: Border.all(color: AppColors.gualda),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.person, color: AppColors.rojo, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  tr('오늘의 학습'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.rojo,
                    letterSpacing: -0.1,
                  ),
                ),
                const SizedBox(height: 8),
                const _TodayMission(),
                const SizedBox(height: 22),
                Row(
                  children: [
                    SolMark(size: 22),
                    SizedBox(width: 8),
                    Text(
                      tr('메인 메뉴'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.tinta,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _MenuGrid(),
                const SizedBox(height: 28),
                const BandDivider(),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    tr('헝가리어유니버스 · 2026'),
                    style: TextStyle(
                      color: AppColors.tintaLight,
                      fontSize: 11,
                      letterSpacing: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 홈 '오늘의 학습' — 첫 미완료 에피소드와 실제 진행도 연결.
class _TodayMission extends StatefulWidget {
  const _TodayMission();

  @override
  State<_TodayMission> createState() => _TodayMissionState();
}

class _TodayMissionState extends State<_TodayMission> with ScriptReload {
  @override
  void onScript() => _load();

  Dialogue? _d;
  bool _resume = false;

  @override
  void initState() {
    super.initState();
    UiLang.contentRev.addListener(_redraw);
    _load();
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    UiLang.contentRev.removeListener(_redraw);
    super.dispose();
  }

  /// 검수된 회화에서 고른다 — 마지막으로 연 편, 없으면 첫 편(무료). 옛 스타터 편(L1 · 첫 인사)은 쓰지 않는다(12-08 화면 리뷰).
  Future<void> _load() async {
    final svc = DialogueService.instance;
    await svc.ensureLoaded();
    final last = svc.lastOpenedId != null ? svc.byId(svc.lastOpenedId!) : null;
    final d = last ?? (svc.all.isNotEmpty ? svc.all.first : null);
    if (mounted) {
      setState(() {
        _d = d;
        _resume = last != null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) return const SizedBox(height: 120);
    return InkWell(
      onTap: () async {
        await openDialogue(context, d);
        _load();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.rojoDeep, AppColors.rojo],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(_resume ? '이어서 읽기' : '오늘의 컷'),
              style: const TextStyle(
                color: AppColors.gualdaBright,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${d.emoji} ${d.title}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.cal,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${tr(DialogueService.levelKo[d.region] ?? d.region)} · ${tr(DialogueService.topicKo[d.topic] ?? d.topic)} · ${trf('{0}턴', [d.turns.length])}',
              style: TextStyle(color: AppColors.cal.withValues(alpha: 0.85), fontSize: 12),
            ),
            const SizedBox(height: 10),
            Text(
              d.turns.first.tl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.cal, fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    // 묶음 순서 = 일본어앱 배우기(2026-11-07): 기초 → 문법 → 회화 → 단어 → 참고. 에피소드는 「학습」 탭.
    final sections = <(String, List<_MenuItem>)>[
      (tr('정규과정'), [
        _MenuItem(label: tr('L0 자주 쓰는 문장'), sub: 'Mondatok', badge: 'L0', color: AppColors.matcha, // 토크버스 커리큘럼 L0(2026-12-02, 베트남어앱 과정을 옮김) — 무료
          builder: (_) => const L0CourseScreen()),
        _MenuItem(label: tr('언어감각 익히기'), sub: 'Nyelvérzék', badge: 'L', color: AppColors.ai, // 일본어앱 정규과정(빌드 96~112, 2026-11-18 전달)
          builder: (_) => const SenseCourseScreen()),
      ]),
      (tr('기초'), [
        _MenuItem(label: tr('알파벳과 발음'), sub: 'Ábécé', badge: 'gy', color: AppColors.magyar, // 일본어앱 「50음도와 발음」 자리(2026-11-08)
          builder: (_) => const AlphabetScreen()),
      ]),
      (tr('문법'), [
        _MenuItem(label: tr('문법'), sub: 'Nyelvtan', badge: 'G', color: AppColors.rojoDeep,
          builder: (_) => const GrammarHubScreen()),
        _MenuItem(label: tr('접미사'), sub: 'Ragok', badge: '-ból', color: AppColors.beni, // 헝가리어 강점(UX 시안 01)
          builder: (_) => const SuffixMapScreen()),
        // 「동사 활용」은 헝가리어 자료가 생길 때까지 숨긴다(verbs_core.json 이 빈 틀 — 12-08 화면 리뷰)
      ]),
      (tr('회화'), [
        _MenuItem(label: tr('회화'), sub: 'Beszélgetés', badge: 'Ch', color: AppColors.rojo,
          builder: (_) => const DialogueHomeScreen()),
        // 맞춤 회화(AI 다이얼로그 작성, 일본어앱과 같게 — CURRICULUM_SPEC §11): 작성기가 켜지고 사용자가 정할 때까지 숨김(kCustomScriptLive=false)
        if (kCustomScriptLive)
          _MenuItem(label: tr('맞춤 회화 만들기'), sub: 'AI', badge: '✨', color: AppColors.kinDeep,
            builder: (_) => const CustomScriptScreen()),
        _MenuItem(label: tr('문장 말하기'), sub: 'Beszéd', badge: '🎙', color: AppColors.rojo,
          builder: (_) => const SpeakingPracticeScreen()),
        _MenuItem(label: tr('문장 카드'), sub: 'Mondatok', badge: 'S', color: AppColors.tinta,
          builder: (_) => const SentenceFlashcardScreen()),
      ]),
      (tr('단어'), [
        _MenuItem(label: tr('절벽 단어'), sub: 'L0~L3', badge: 'F', color: AppColors.magyar,
          builder: (_) => const WordFreqScreen()),
        _MenuItem(label: tr('단어 카드'), sub: 'Kártyák', badge: 'R', color: AppColors.gualdaDeep,
          builder: (_) => const WordFlashcardScreen()),
        _MenuItem(label: tr('단어 퀴즈'), sub: 'Kvíz', badge: '?', color: AppColors.beni, // 일본어앱 퀴즈 복습(빌드 110) — 3단계·4지선다
          builder: (_) => const WordQuizHomeScreen()),
        _MenuItem(label: tr('단어'), sub: 'Szókincs', badge: 'W', color: AppColors.oliva,
          builder: (_) => const TopicVocabScreen()),
        _MenuItem(label: tr('표현'), sub: 'Kifejezés', badge: 'E', color: AppColors.rojoLight,
          builder: (_) => TopicVocabScreen(
              title: tr('주제별 표현'),
              asset: 'assets/data/vocab/travel_expressions.json')),
      ]),
      (tr('참고'), [
        _MenuItem(label: tr('청크 검색'), sub: 'Keresés', badge: '🔍', color: AppColors.gualdaDeep,
          builder: (_) => const ChunkSearchScreen()),
      ]),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 토크버스 커리큘럼 — 전 언어 공통 메뉴, 홈 첫 칸(사용자 지시 2026-11-22, 기준 ~/talkverse/CURRICULUM_SPEC.md · 일본어앱 ceb91c3)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: Text(tr('토크버스 커리큘럼'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
        ),
        const CurriculumHomeCard(),
        const SizedBox(height: 10),
        for (final (title, items) in sections) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 8),
            child: Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.tintaLight)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 150, // 고정 높이 — 아이패드 왼쪽 좁은 칸(300~440)에서 비율로 잡으면 아래가 넘친다
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => _MenuTile(item: items[i]),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _MenuItem {
  final String label;
  final String sub;
  final String badge;
  final Color color;
  final WidgetBuilder builder;
  _MenuItem({
    required this.label,
    required this.sub,
    required this.badge,
    required this.color,
    required this.builder,
  });
}

class _MenuTile extends StatelessWidget {
  final _MenuItem item;
  const _MenuTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openPane(context, item.builder),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cal,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.gualda),
          boxShadow: const [
            BoxShadow(color: Color(0x1A32325D), blurRadius: 5, offset: Offset(0, 2), spreadRadius: -1),
            BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1), spreadRadius: -1),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TileBadge(text: item.badge, size: 44, color: item.color),
              const SizedBox(height: 8),
              Text(
                item.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.tinta,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.sub,
                style: const TextStyle(fontSize: 10, color: AppColors.tintaLight),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 홈 머리의 🔥 칩 — 커리큘럼 연속 학습 일수. 0 이면 그리지 않는다(옛 고정값 1 — 외부 리뷰 12-13).
class _HomeStreak extends StatefulWidget {
  const _HomeStreak();
  @override
  State<_HomeStreak> createState() => _HomeStreakState();
}

class _HomeStreakState extends State<_HomeStreak> {
  final _svc = CurriculumService.instance;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _svc.changed.addListener(_refresh);
    _svc.ensureLoaded().then((_) => _refresh());
  }

  @override
  void dispose() {
    _svc.changed.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    final n = _ready ? _svc.state.streakShown(_svc.today) : 0;
    return n > 0 ? StreakChip(days: n) : const SizedBox.shrink();
  }
}
