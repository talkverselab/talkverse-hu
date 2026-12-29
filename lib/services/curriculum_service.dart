import '../core/l10n.dart';
import 'learner_prefs.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/embed_env.dart';
import '../core/prefs.dart';
import '../data/entitlement.dart';
import 'dialogue_service.dart';

/// 토크버스 커리큘럼 — 전 언어 공통 기준(`~/talkverse/CURRICULUM_SPEC.md`, 2026-11-22).
///
/// 회화 레벨(R0~R4)에서 학습자가 다이얼로그 3·5·10편을 골라 코스로 묶고 → 편마다 듣기·확인 문제 → 코스 시험 80% 이상이면 통과.
/// 틀린 문제·연습한 줄은 간격 반복(1일 → 3일 → 7일) 복습 대기열에. 하루 목표(새 편 1·2·3 + 복습)와 연속 일수.
/// 저장 = 기기(`curriculum_v1`, 키 이름은 전 언어 같게 — Prefs 가 언어 접두를 붙인다). 서버 동기화는 나중에 uk 가 붙인다.

/// 간격 반복 간격(일). 맞히면 다음 간격, 틀리면 처음(1일)으로. 마지막(7일)을 맞히면 대기열에서 졸업.
const kReviewSteps = [1, 3, 7];

/// 통과 기준(%) — 사용자 원문 「80% 이상이 넘으면 코스가 넘어가고」.
const kPassPercent = 80;

/// 점수 = 정답 수 / 문제 수, 소수점 버림.
int scorePercent(int correct, int total) => total <= 0 ? 0 : (correct * 100) ~/ total;
bool isPass(int correct, int total) => scorePercent(correct, total) >= kPassPercent;

String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}
String addDays(String day, int n) {
  final d = parseYmd(day);
  return ymd(DateTime(d.year, d.month, d.day + n));
}

/// 복습 한 줄. lineId = `<편id>#<턴번호>`.
class ReviewItem {
  final String lineId;
  String due; // yyyy-MM-dd
  int step; // kReviewSteps 의 몇 번째 간격까지 왔나
  ReviewItem(this.lineId, this.due, this.step);
  factory ReviewItem.fromJson(Map j) => ReviewItem('${j['lineId']}', '${j['due']}', (j['step'] as num?)?.toInt() ?? 0);
  Map<String, dynamic> toJson() => {'lineId': lineId, 'due': due, 'step': step};
  String get dialogueId => lineId.split('#').first;
  int get turn => int.tryParse(lineId.split('#').last) ?? 0;
}

class Course {
  final String id;
  final List<String> dialogueIds;
  final List<String> practiced;
  final List<int> examScores;
  String? passedAt;
  Course(this.id, this.dialogueIds, {List<String>? practiced, List<int>? examScores, this.passedAt})
      : practiced = practiced ?? [],
        examScores = examScores ?? [];
  factory Course.fromJson(Map j) => Course(
        '${j['id']}',
        [for (final x in (j['dialogueIds'] as List? ?? const [])) '$x'],
        practiced: [for (final x in (j['practiced'] as List? ?? const [])) '$x'],
        examScores: [for (final x in (j['examScores'] as List? ?? const [])) (x as num).toInt()],
        passedAt: j['passedAt'] as String?,
      );
  Map<String, dynamic> toJson() => {'id': id, 'dialogueIds': dialogueIds, 'practiced': practiced, 'examScores': examScores, 'passedAt': passedAt};
  bool get allPracticed => dialogueIds.every(practiced.contains);
  bool get passed => passedAt != null;
}

/// `curriculum_v1` 한 벌. 기준 형식 + `today`(오늘 한 양 — 홈 카드 진행 막대용, 기준 문서에 없는 칸이라 uk 에 알림).
class CurriculumState {
  String? level;
  int dailyGoal; // 새 편 수: 1 가볍게 · 2 보통 · 3 집중
  Course? course;
  final List<String> passedDialogues;
  final List<ReviewItem> review;
  int streakCount;
  String? streakLastDay;
  String? todayDay;
  int todayNew, todayReview;

  CurriculumState({
    this.level,
    this.dailyGoal = 2,
    this.course,
    List<String>? passedDialogues,
    List<ReviewItem>? review,
    this.streakCount = 0,
    this.streakLastDay,
    this.todayDay,
    this.todayNew = 0,
    this.todayReview = 0,
  })  : passedDialogues = passedDialogues ?? [],
        review = review ?? [];

  factory CurriculumState.fromJson(Map j) {
    final st = (j['streak'] as Map?) ?? const {};
    final td = (j['today'] as Map?) ?? const {};
    return CurriculumState(
      level: j['level']?.toString(),
      dailyGoal: (j['dailyGoal'] as num?)?.toInt() ?? 2,
      course: j['course'] is Map ? Course.fromJson(j['course'] as Map) : null,
      passedDialogues: [for (final x in (j['passedDialogues'] as List? ?? const [])) '$x'],
      review: [for (final x in (j['review'] as List? ?? const [])) if (x is Map) ReviewItem.fromJson(x)],
      streakCount: (st['count'] as num?)?.toInt() ?? 0,
      streakLastDay: st['lastDay'] as String?,
      todayDay: td['day'] as String?,
      todayNew: (td['new'] as num?)?.toInt() ?? 0,
      todayReview: (td['review'] as num?)?.toInt() ?? 0,
    );
  }
  Map<String, dynamic> toJson() => {
        'level': level, // 단계 번호를 문자열 '1'..'5' 로(§12 끝줄, ja 기준 — 읽을 때는 숫자도 받음)
        'dailyGoal': dailyGoal,
        'course': course?.toJson(),
        'passedDialogues': passedDialogues,
        'review': [for (final r in review) r.toJson()],
        'streak': {'count': streakCount, 'lastDay': streakLastDay},
        'today': {'day': todayDay, 'new': todayNew, 'review': todayReview},
      };

  void _rollDay(String today) {
    if (todayDay == today) return;
    todayDay = today;
    todayNew = 0;
    todayReview = 0;
  }

  /// 오늘 복습할 줄(기한이 오늘이거나 지난 것).
  List<ReviewItem> dueReview(String today) => review.where((r) => r.due.compareTo(today) <= 0).toList();

  /// 오늘 남은 새 편 수.
  int newLeft(String today) => max(0, dailyGoal - (todayDay == today ? todayNew : 0));

  /// 오늘 분량을 다 했나(복습 0 + 새 편 목표 채움).
  bool dayDone(String today) => dueReview(today).isEmpty && newLeft(today) == 0;

  /// 줄을 대기열에 넣는다(이미 있으면 그대로). 내일부터.
  void enqueue(String lineId, String today) {
    if (review.any((r) => r.lineId == lineId)) return;
    review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
  }

  /// 복습·연습 문제 한 개의 결과. 맞히면 다음 간격(마지막을 맞히면 졸업), 틀리면 1일 뒤 처음 간격으로.
  void grade(String lineId, bool correct, String today, {bool countReview = true}) {
    _rollDay(today);
    final i = review.indexWhere((r) => r.lineId == lineId);
    if (countReview && i >= 0 && review[i].due.compareTo(today) <= 0) todayReview++;
    if (!correct) {
      if (i >= 0) {
        review[i]
          ..step = 0
          ..due = addDays(today, kReviewSteps[0]);
      } else {
        review.add(ReviewItem(lineId, addDays(today, kReviewSteps[0]), 0));
      }
      _touchStreak(today);
      return;
    }
    if (i < 0) return _touchStreak(today);
    final next = review[i].step + 1;
    if (next >= kReviewSteps.length) {
      review.removeAt(i);
    } else {
      review[i]
        ..step = next
        ..due = addDays(today, kReviewSteps[next]);
    }
    _touchStreak(today);
  }

  /// 편 연습을 마침 — 코스의 연습 표시 + 오늘 새 편 +1 + 그 편 줄을 대기열에.
  void markPracticed(String dialogueId, Iterable<int> turns, String today) {
    _rollDay(today);
    final c = course;
    if (c != null && c.dialogueIds.contains(dialogueId) && !c.practiced.contains(dialogueId)) {
      c.practiced.add(dialogueId);
      todayNew++;
    }
    for (final t in turns) {
      enqueue('$dialogueId#$t', today);
    }
    _touchStreak(today);
  }

  /// 코스 시험 결과. 통과면 코스 완료·통과 편 기록, 아니면 틀린 편의 연습 표시를 지워 다시 연습하게.
  bool recordExam(int correct, int total, Set<String> wrongDialogues, String today, {int passPercent = kPassPercent}) {
    final c = course;
    if (c == null) return false;
    final s = scorePercent(correct, total);
    c.examScores.add(s);
    if (s >= passPercent) {
      c.passedAt = today;
      for (final id in c.dialogueIds) {
        if (!passedDialogues.contains(id)) passedDialogues.add(id);
      }
      return true;
    }
    c.practiced.removeWhere(wrongDialogues.contains);
    return false;
  }

  /// 오늘 분량을 처음 다 했을 때 연속 일수를 올린다(어제도 했으면 +1, 아니면 1).
  void _touchStreak(String today) {
    if (!dayDone(today) || streakLastDay == today) return;
    streakCount = streakLastDay == addDays(today, -1) ? streakCount + 1 : 1;
    streakLastDay = today;
  }

  /// 화면에 보일 연속 일수(어제·오늘 끊기지 않았을 때만).
  int streakShown(String today) => streakLastDay == today || streakLastDay == addDays(today, -1) ? streakCount : 0;
}

/// 확인 문제 한 개.
class CurQuestion {
  final String dialogueId;
  final int turn;
  final String kind; // meaning · blank
  final String prompt; // 보여 줄 줄(빈칸이면 ＿＿ 가 들어간 글)
  final String hint; // 아래 작은 글(뜻 고르기 = 없음, 빈칸 = 우리말 뜻)
  final List<String> choices;
  final int answer;
  const CurQuestion(this.dialogueId, this.turn, this.kind, this.prompt, this.hint, this.choices, this.answer);
  String get lineId => '$dialogueId#$turn';
}

/// 편의 줄로 문제를 만든다 — 뜻 고르기(4지선다)와 빈칸 낱말 고르기를 번갈아. 줄 수만큼, 최대 [limit].
/// [pool] = 오답 보기를 뽑을 다른 편들(같은 레벨). 같은 [seed] 면 같은 문제.
List<CurQuestion> buildQuestions(Dialogue d, {required int limit, List<Dialogue> pool = const [], int seed = 0, Set<int>? onlyTurns}) {
  final rnd = Random(seed ^ d.id.hashCode);
  final turns = d.turns.where((t) => t.tl.trim().isNotEmpty && t.ko.trim().isNotEmpty && (onlyTurns == null || onlyTurns.contains(t.num))).toList()..shuffle(rnd);
  final kos = <String>{for (final t in d.turns) t.ko.trim(), for (final p in pool) for (final t in p.turns) t.ko.trim()}..removeWhere((s) => s.isEmpty);
  final words = <String>{for (final t in d.turns) for (final l in t.lemmas) l.surface, for (final p in pool) for (final t in p.turns) for (final l in t.lemmas) l.surface}
    ..removeWhere((s) => s.trim().isEmpty);
  final out = <CurQuestion>[];
  for (final t in turns) {
    if (out.length >= limit) break;
    final ja = LearnerPrefs.fill(t.tl);
    // 헝가리어: 낱말 통째로만(「az」이 「azt」 안에서 잡히지 않게)
    RegExp whole(String w) => RegExp('(?<![\\p{L}])${RegExp.escape(w)}(?![\\p{L}])', unicode: true);
    final lem = t.lemmas.where((l) => l.surface.length >= 2 && whole(l.surface).hasMatch(ja)).toList();
    if (out.length.isOdd && lem.isNotEmpty && words.length >= 4) {
      final l = lem[rnd.nextInt(lem.length)];
      final wrong = (words.toList()..remove(l.surface)..shuffle(rnd)).take(3).toList();
      final ch = [l.surface, ...wrong]..shuffle(rnd);
      out.add(CurQuestion(d.id, t.num, 'blank', ja.replaceFirst(whole(l.surface), '＿＿'), t.ko, ch, ch.indexOf(l.surface)));
      continue;
    }
    final right = t.ko.trim();
    final wrong = (kos.toList()..remove(right)..shuffle(rnd)).take(3).toList();
    if (wrong.length < 3) continue;
    final ch = [right, ...wrong]..shuffle(rnd);
    out.add(CurQuestion(d.id, t.num, 'meaning', ja, '', ch, ch.indexOf(right)));
  }
  return out;
}

/// 코스 시험 문제 수: 편당 최소 3, 전체 최대 30.
int examPerDialogue(int dialogues) => dialogues <= 0 ? 0 : max(3, min(10, 30 ~/ dialogues));

/// 추천으로 채우기: 아직 통과·선택 안 한 편에서 주제가 겹치지 않게 돌아가며.
List<String> recommend(List<Dialogue> levelList, Set<String> passed, Set<String> picked, int count) {
  final left = levelList.where((d) => !passed.contains(d.id) && !picked.contains(d.id)).toList();
  final byTopic = <String, List<Dialogue>>{};
  for (final d in left) {
    byTopic.putIfAbsent(d.topic, () => []).add(d);
  }
  final usedTopics = <String>{
    for (final id in picked)
      for (final d in levelList)
        if (d.id == id) d.topic
  };
  final out = <String>[];
  var round = 0;
  while (out.length + picked.length < count && byTopic.values.any((l) => l.length > round)) {
    for (final isl in [...byTopic.keys.where((k) => !usedTopics.contains(k)), ...byTopic.keys.where(usedTopics.contains)]) {
      if (out.length + picked.length >= count) break;
      final l = byTopic[isl]!;
      if (l.length > round) out.add(l[round].id);
    }
    round++;
  }
  return out;
}

class CurriculumService {
  CurriculumService._();
  static final CurriculumService instance = CurriculumService._();
  static const key = 'curriculum_v1';

  CurriculumState state = CurriculumState();
  bool _loaded = false;
  final ValueNotifier<int> changed = ValueNotifier(0);

  /// 테스트에서 날짜를 고정할 때.
  @visibleForTesting
  DateTime Function() now = DateTime.now;
  String get today => ymd(now());

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    await DialogueService.instance.ensureLoaded();
    final raw = (await Prefs.getInstance()).getString(key);
    if (raw != null) {
      try {
        state = CurriculumState.fromJson(json.decode(raw) as Map);
      } catch (_) {}
    }
    await _loadContent();
    _loaded = true;
  }

  Future<void> save() async {
    await (await Prefs.getInstance()).setString(key, json.encode(state.toJson()));
    changed.value++;
  }

  // ── 단계(§12, 11-23 사용자 지시 「내용도 모두 DB에서 · 5단계까지」) ──
  // 단계 목록·단계별 편은 `assets/curriculum_hu.json`(기본값) → 서버 `talkverse.uk/api/curriculum/hu` 의 rev 가 더 높으면 받아 둔 것.
  // JSON 이 없거나 읽기 실패면 옛 동작(회화 레벨 R 기준). 앱에 없는 편 id 는 건너뛰고, 편이 0개인 단계는 숨긴다.
  static const contentAsset = 'assets/curriculum_hu.json';
  static const contentUrl = 'https://talkverse.uk/api/curriculum/hu';
  List<Map<String, dynamic>>? _stages; // null = 옛 동작
  @visibleForTesting
  set stagesForTest(List<Map<String, dynamic>>? s) => _stages = s;
  bool get stageMode => _stages != null;

  Future<File> _cacheFile() async => File('${await dataDir()}/curriculum_hu.json');

  Future<void> _loadContent() async {
    Map<String, dynamic>? best;
    try {
      best = json.decode(utf8.decode((await rootBundle.load(assetPath(contentAsset))).buffer.asUint8List())) as Map<String, dynamic>;
    } catch (_) {}
    try {
      final f = await _cacheFile();
      if (await f.exists()) {
        final c = json.decode(await f.readAsString()) as Map<String, dynamic>;
        if (((c['rev'] as num?) ?? 0) > ((best?['rev'] as num?) ?? -1)) best = c;
      }
    } catch (_) {}
    _applyContent(best);
    _refreshContent((best?['rev'] as num?)?.toInt() ?? 0);
  }

  void _applyContent(Map<String, dynamic>? m) {
    freeSteps = (m?['freeSteps'] as num?)?.toInt() ?? 2;
    freeSenseLevels = (m?['freeSenseLevels'] as num?)?.toInt() ?? 5;
    final st = m?['stages'];
    if (st is! List || st.isEmpty) {
      _stages = null;
      return;
    }
    _stages = [for (final x in st) if (x is Map) Map<String, dynamic>.from(x)]..sort((a, b) => ((a['n'] as num?) ?? 0).compareTo((b['n'] as num?) ?? 0));
    // 옛 R 값을 단계로(R0·R1 → 1, R2 → 2 …)
    final lv = state.level;
    if (lv != null && lv.startsWith('R')) {
      final r = int.tryParse(lv.substring(1)) ?? 1;
      state.level = '${r <= 1 ? 1 : r}';
    }
  }

  /// 서버에 더 새 판이 있으면 받아 두고 바로 쓴다(실패·404 면 그대로).
  Future<void> _refreshContent(int have) async {
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final res = await (await client.getUrl(Uri.parse(contentUrl))).close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return;
      final body = await res.transform(utf8.decoder).join();
      final m = json.decode(body) as Map<String, dynamic>;
      if (((m['rev'] as num?) ?? 0) <= have || m['stages'] is! List) return;
      await (await _cacheFile()).writeAsString(body, flush: true);
      _applyContent(m);
      changed.value++;
    } catch (_) {}
  }

  /// 고를 수 있는 단계(편이 있는 것만). 옛 동작이면 회화 레벨.
  List<String> get levels => stageMode
      ? [for (final s in _stages!) if (levelList('${s['n']}').isNotEmpty) '${s['n']}']
      : [for (final l in DialogueService.levels) if (DialogueService.instance.count(l) > 0) l];

  String levelTitle(String lv) {
    if (stageMode) {
      final s = _stages!.where((x) => '${x['n']}' == lv).firstOrNull;
      final t = '${s?['title'] ?? '$lv단계'}';
      // 「1단계」는 틀 문구 「{0}단계」로 옮긴다(tr 만으로는 못 찾아 모든 화면 언어에서 한국어로 남았다, NOTICES 12-10 10:55)
      final m = RegExp(r'^(\d+)단계$').firstMatch(t);
      return m != null ? trf('{0}단계', [m[1]!]) : t;
    }
    return DialogueService.levelKo[lv] ?? lv;
  }

  String levelDesc(String lv) => stageMode ? '${_stages!.where((x) => '${x['n']}' == lv).firstOrNull?['desc'] ?? ''}' : '';

  /// 단계의 편 — 이용권이 없으면 열 수 있는 편만(코스 고르기·추천·연습·시험·편 수 모두 이 목록, 12-03 전 언어 통일).
  /// 이용권을 사면 전편이 들어온다. 열 수 있는 편이 하나도 없는 단계는 전편을 그대로 보여 준다(단계 자체가 잠겨 있다).
  List<Dialogue> levelList([String? level]) {
    final lv = level ?? state.level;
    final List<Dialogue> all;
    if (!stageMode) {
      all = DialogueService.instance.list(region: lv);
    } else {
      final s = _stages!.where((x) => '${x['n']}' == lv).firstOrNull;
      all = [for (final id in (s?['dialogueIds'] as List? ?? const [])) ?DialogueService.instance.byId('$id')];
    }
    final open = [for (final d in all) if (!locked(dialogueFree(d))) d];
    return open.isEmpty ? all : open;
  }

  int count(String lv) => levelList(lv).length;

  /// 문제 오답 보기를 뽑을 편들 = 그 편이 든 단계(옛 동작이면 같은 회화 레벨).
  List<Dialogue> poolFor(Dialogue d) {
    if (!stageMode) return DialogueService.instance.list(region: d.region);
    for (final s in _stages!) {
      if ((s['dialogueIds'] as List? ?? const []).contains(d.id)) return levelList('${s['n']}');
    }
    return DialogueService.instance.list(region: d.region);
  }

  // ── 이용권 잠금(PAYWALL_SPEC 11-23): 값은 커리큘럼 JSON(서버) — 없으면 기본(1단계·문법 2스텝·언어감각 S5 까지 무료) ──
  int freeSteps = 2;
  int freeSenseLevels = 5; // S5 까지 무료(전 언어 통일 2026-11-29)

  /// 이 단계가 무료인가 — JSON 의 free, 없으면 첫 단계만. 옛 동작(R)이면 R0·R1 무료.
  bool stageFree(String? lv) {
    if (!stageMode) return lv == 'R0' || lv == 'R1';
    final s = _stage(lv);
    if (s != null && s['free'] is bool) return s['free'] as bool;
    return _stages!.isNotEmpty && '${_stages!.first['n']}' == lv;
  }

  /// 회화 편이 무료인가 — 편 파일에 `free` 가 붙은 편만(L1 절반 · L2·L3 다섯 편씩, 12-03 전 언어 통일). 옛 L1 이야기(앱 안 5편)는 그대로 무료.
  static bool dialogueFree(Dialogue d) => d.free || d.region == 'R0' || d.region == 'L1';

  /// 홈·회화 첫 화면 카드(첫 대사와 그림이 보인다)에 올릴 편 — 마지막으로 연 편, 그 편이 잠겼으면(이용권이 끝난 뒤 등) 열려 있는 첫 편(12-29).
  static Dialogue? cardDialogue(List<Dialogue> all, String? lastId) {
    final open = all.where((d) => !locked(dialogueFree(d)));
    return open.where((d) => d.id == lastId).firstOrNull ?? open.firstOrNull;
  }

  /// 잠겼나 = 무료가 아니고 이용권도 없음. [premium] 은 시험용.
  static bool locked(bool free, {bool? premium}) => !free && !(premium ?? Entitlement.premium);

  // 단계별 설정(§12 — 「내용은 모두 DB 에서」, uk 11-23): JSON 값이 있으면 그것, 없으면 기본값.
  Map<String, dynamic>? _stage(String? lv) => stageMode ? _stages!.where((x) => '${x['n']}' == lv).firstOrNull : null;

  /// 고를 편 수 선택지(기본 3·5·10).
  List<int> pickFor(String? lv) {
    final p = [for (final x in (_stage(lv)?['pick'] as List? ?? const [])) if (x is num && x > 0) x.toInt()];
    return p.isEmpty ? const [3, 5, 10] : p;
  }

  /// 통과 점수(기본 80).
  int passFor(String? lv) => (_stage(lv)?['pass'] as num?)?.toInt() ?? kPassPercent;

  /// 하루 새 편 수 — 가볍게·보통·집중(기본 1·2·3).
  Map<String, int> dailyFor(String? lv) {
    final d = _stage(lv)?['daily'];
    int v(String k, int def) => d is Map && d[k] is num ? (d[k] as num).toInt() : def;
    return {'light': v('light', 1), 'normal': v('normal', 2), 'focus': v('focus', 3)};
  }

  /// 레벨(단계)의 편을 모두 통과했나.
  bool levelDone(String level) {
    final l = levelList(level);
    return l.isNotEmpty && l.every((d) => state.passedDialogues.contains(d.id));
  }

  /// 다음 단계(편이 있는 것), 없으면 null.
  String? nextLevel(String level) {
    final lv = levels;
    final i = lv.indexOf(level);
    return i >= 0 && i + 1 < lv.length ? lv[i + 1] : null;
  }

  Future<void> startCourse(List<String> ids) async {
    state.course = Course('c${now().millisecondsSinceEpoch}', ids);
    await save();
  }
}
