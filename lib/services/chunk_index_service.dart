import '../embed.dart';
import '../screens/episode_screen.dart';
import '../screens/grammar_lesson_screen.dart';
import '../data/entitlement.dart';
import 'curriculum_service.dart';
import 'script_sync.dart';
import 'speak_match.dart';
import '../core/l10n.dart';

/// 검색 대상 문장 — 회화 턴 + 문법 예문.
class IndexedSentence {
  final String tl; // 대상어
  final String rd; // 한글 독음
  final String ko; // 뜻
  final String _source, title; // 틀 '회화 · {0}' | '문법 · {0}' 과 그 자리에 들어갈 제목
  final String gender; // TTS 음성
  const IndexedSentence(this.tl, this.rd, this.ko, this._source, this.gender, {this.title = ''});

  /// 화면에 보일 출처 — 제목을 먼저 옮기고 틀에 넣는다(붙인 뒤에는 번역을 못 찾는다, 12-26).
  String get source => trf(_source, [UiLang.tr(title)]);
}

/// 청크 = 단어 1개 또는 이어진 단어 2~3개. 검색어가 들어간 청크별로 문장을 모은다.
class ChunkHit {
  final String chunk;
  final List<IndexedSentence> sentences;
  const ChunkHit(this.chunk, this.sentences);
}

/// 전 문장 청크 역인덱스 (언어 중립 — 띄어쓰기 단위).
class ChunkIndexService {
  ChunkIndexService._();
  static final ChunkIndexService instance = ChunkIndexService._();

  final List<IndexedSentence> _all = [];
  final Map<String, Set<int>> _index = {}; // 정규화 청크 → 문장 번호
  final Map<String, Map<String, int>> _surface = {}; // 정규화 청크 → 원형 빈도
  (bool, int, int)? _loadedFor; // 색인을 만든 때의 (이용권, 무료 문법 스텝 수, 원고 판) — 달라지면 다시 만든다

  List<IndexedSentence> get all => _all;

  /// 이용권 없이 열 수 있는 문법 스텝만 — 문법 목록과 같은 판정(앞 [CurriculumService.freeSteps] 스텝, 12-29).
  static List<GrammarLesson> openLessons(List<GrammarLesson> all) => [
        for (final (i, l) in all.indexed)
          if (!CurriculumService.locked(i < CurriculumService.instance.freeSteps)) l,
      ];

  Future<void> ensureLoaded() async {
    await CurriculumService.instance.ensureLoaded();
    final now = (Entitlement.premium, CurriculumService.instance.freeSteps, ScriptSync.instance.rev);
    if (_loadedFor == now) return;
    await EpisodeCatalog.instance.ensureLoaded();
    final titles = {
      for (final m in EpisodeCatalog.instance.all) '${m.level}/${m.id}': m.title,
    };
    final turns = await appDb.select(appDb.turns).get();
    final lessons = openLessons(await GrammarLesson.loadAll());
    _all.clear();
    _index.clear();
    _surface.clear();
    for (final t in turns) {
      _add(IndexedSentence(
        t.es,
        t.rd ?? '',
        t.ko ?? '',
        '회화 · {0}',
        EpisodeCatalog.instance.speaker(t.level, t.speaker).gender,
        title: titles['${t.level}/${t.episodeId}'] ?? t.level,
      ));
    }
    for (final l in lessons) {
      for (final p in l.patterns) {
        for (final ex in (p['examples'] as List? ?? const []).whereType<Map>()) {
          final tl = '${ex['tl'] ?? ''}';
          if (tl.isEmpty) continue;
          _add(IndexedSentence(tl, '${ex['rd'] ?? ''}', '${ex['ko'] ?? ''}',
              '문법 · {0}', 'female', title: l.title));
        }
      }
    }
    _loadedFor = now;
  }

  static final _wordRe = RegExp(r"[\p{L}\p{M}\p{N}'’-]+", unicode: true);

  void _add(IndexedSentence s) {
    final idx = _all.length;
    _all.add(s);
    final raw = _wordRe.allMatches(s.tl).map((m) => m.group(0)!).toList();
    for (var n = 1; n <= 3; n++) {
      for (var i = 0; i + n <= raw.length; i++) {
        final surface = raw.sublist(i, i + n).join(' ');
        final key = _norm(surface);
        if (key.isEmpty) continue;
        _index.putIfAbsent(key, () => {}).add(idx);
        final sf = _surface.putIfAbsent(key, () => {});
        sf[surface] = (sf[surface] ?? 0) + 1;
      }
    }
  }

  static String _norm(String s) => SpeakMatch.words(s).join(' ');

  static bool _hasHangul(String s) => RegExp(r'[가-힣]').hasMatch(s);

  String _display(String key) {
    final sf = _surface[key];
    if (sf == null || sf.isEmpty) return key;
    return (sf.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).first.key;
  }

  /// 자주 나오는 단어 (검색 전 추천 칩).
  List<String> topWords(int n) {
    final singles = _index.entries.where((e) => !e.key.contains(' ') && e.key.length > 1).toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    return [for (final e in singles.take(n)) _display(e.key)];
  }

  List<ChunkHit> search(String query) {
    final q = query.trim();
    if (q.isEmpty) return const [];
    // 한글 → 뜻·독음에서 찾는다.
    if (_hasHangul(q)) {
      final hits = [
        for (final s in _all)
          if (s.ko.contains(q) || s.rd.contains(q)) s,
      ];
      return hits.isEmpty ? const [] : [ChunkHit(q, hits)];
    }
    final nq = _norm(q);
    // 화면에 보이는 뜻(고른 화면 언어)에서도 찾는다 — 한국어를 모르는 학습자가 자기 말로 찾게(12-26).
    final meant = byMeaning(_all, q);
    if (nq.isEmpty) return [if (meant.isNotEmpty) ChunkHit(q, meant)];
    final keys = _index.keys.where((k) => k.contains(nq)).toList()
      ..sort((a, b) {
        final ea = a == nq ? 0 : (a.startsWith(nq) ? 1 : 2);
        final eb = b == nq ? 0 : (b.startsWith(nq) ? 1 : 2);
        if (ea != eb) return ea.compareTo(eb);
        final c = _index[b]!.length.compareTo(_index[a]!.length);
        return c != 0 ? c : a.length.compareTo(b.length);
      });
    return [
      if (meant.isNotEmpty && !_index.containsKey(nq)) ChunkHit(q, meant),
      for (final k in keys.take(40))
        ChunkHit(_display(k), [for (final i in _index[k]!) _all[i]]),
      if (meant.isNotEmpty && _index.containsKey(nq)) ChunkHit(q, meant),
    ];
  }

  /// 옮긴 뜻에 [q] 가 든 문장. 로마자 등은 낱말 첫머리에서만 맞춘다(「art」 가 「start」 에 걸리지 않게).
  static List<IndexedSentence> byMeaning(List<IndexedSentence> all, String q) {
    if (UiLang.code == 'ko' || q.trim().isEmpty) return const [];
    final spaced = RegExp(r'^[\p{Script=Latin}\p{Script=Cyrillic}]', unicode: true).hasMatch(q);
    final re = RegExp('${spaced ? r'(?<![\p{L}\p{M}])' : ''}${RegExp.escape(q.trim())}', unicode: true, caseSensitive: false);
    return [
      for (final s in all)
        if (re.hasMatch(UiLang.tr(s.ko))) s,
    ];
  }
}
