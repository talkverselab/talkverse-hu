import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import '../core/script_reload.dart';
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/prefs.dart';
import '../core/theme.dart';
import '../services/ko_reading.dart';
import '../services/script_sync.dart';
import '../services/dialogue_audio.dart';
import '../services/usage.dart';
import 'l0_map.dart';

/// 토크버스 커리큘럼 L0 — 자주 쓰는 문장, 하루 20문장(베트남어앱 `l0_course_screen.dart` 를 옮김, 2026-12-02 사용자 「L0는 리뷰없이 바로 게시」).
/// 2026-12-13: 하루 20문장을 12문장 안팎 **상황 묶음**으로 나눠 동네 지도의 장소 핀에 건다(`l0_map.dart`, 묶음 표 `hu_l0_bundles.json`).
/// 둘째 묶음부터 **맨 위에 누적 복습(필수)**, 달성률은 낮아도 그대로 보여 주고 칭찬만 한다.
/// 누적 복습 = 플래시카드. 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고, **아는 문장만 체크**한다. 「달성률 보기」로 언제든 끝낸다.
/// 자료 `assets/data/sentences/hu_l0_sentences.json`(만들기 tools/freq/l0_build_hu.py). 문장 그림은 아직 없다. 무료.
class L0Item {
  final String id, hu, rd, ko;
  const L0Item(this.id, this.hu, this.rd, this.ko);
}

/// 상황 묶음 — 문장 번호 목록 + 동네 지도 장소(map_places.json 의 id). 2026-12-13 uk `READY/L0_MAP_GUIDE.md`(본보기 ko f0bcee4·189bcaa, hi a00368d).
class L0Bundle {
  final String id, title, place;
  final List<String> ids;
  const L0Bundle(this.id, this.title, this.place, this.ids);
}

class L0Data {
  /// 묶음 표가 없을 때 이만큼씩 나눈다.
  static const perDay = 12;
  static const asset = 'assets/data/sentences/hu_l0_sentences.json';
  static const bundlePath = 'sentences/hu_l0_bundles.json';
  static Future<List<L0Item>>? _f;
  static void clear() => _f = null;

  /// 지금 쓰는 묶음 차례([load]·[arrange] 가 채운다). n번째 묶음 = bundles[n-1].
  static List<L0Bundle> bundles = const [];
  static List<int> _sizes = const [];

  /// 시험용 — 읽어 둔 문장을 바로 끼운다(파일·서버를 거치지 않게).
  @visibleForTesting
  static void setForTest(List<L0Item> items, [List<L0Bundle> table = const []]) => _f = Future.value(arrange(items, table));
  static Future<List<L0Item>> load() =>
      // loadString 은 큰 파일을 다른 isolate 에서 풀어 위젯 테스트가 멈춘다 — 바이트로 읽어 여기서 푼다.
      // 서버 원고가 있으면 그것, 없으면 앱 안 것(ScriptSync) — L0 문장을 빌드 없이 고칠 수 있게.
      _f ??= _loadAll();

  static Future<List<L0Item>> _loadAll() async {
    final all = parse(await ScriptSync.instance.load(asset.substring('assets/data/'.length)));
    List<L0Bundle> table = const [];
    try {
      table = parseBundles(await ScriptSync.instance.load(bundlePath));
    } catch (_) {}
    final out = arrange(all, table);
    if (table.isNotEmpty) {
      try {
        await L0Progress.migrate(all, bundles);
      } catch (_) {}
    }
    return out;
  }

  static List<L0Bundle> parseBundles(String raw) => [
        for (final s in ((jsonDecode(raw) as Map<String, dynamic>)['sets'] as List? ?? const []).cast<Map>())
          L0Bundle('${s['id']}', '${s['title'] ?? ''}', '${s['place'] ?? ''}', [for (final i in (s['ids'] as List? ?? const [])) '$i']),
      ];

  /// 문장을 묶음 차례로 다시 늘어놓고 [bundles] 를 정한다. 표에 없는 문장은 맨 뒤 묶음에 붙인다.
  /// 표가 없으면 파일 차례대로 [perDay] 개씩 「n묶음」.
  static List<L0Item> arrange(List<L0Item> all, List<L0Bundle> table) {
    final by = {for (final x in all) x.id: x};
    final out = <L0Item>[], sizes = <int>[], kept = <L0Bundle>[];
    for (final t in table) {
      final part = [for (final id in t.ids) ?by.remove(id)];
      if (part.isEmpty) continue;
      out.addAll(part);
      sizes.add(part.length);
      kept.add(L0Bundle(t.id, t.title, t.place, [for (final x in part) x.id]));
    }
    if (by.isNotEmpty && kept.isNotEmpty) {
      final last = kept.removeLast();
      kept.add(L0Bundle(last.id, last.title, last.place, [...last.ids, ...by.keys]));
      out.addAll(by.values);
      sizes[sizes.length - 1] += by.length;
    }
    if (kept.isEmpty) {
      final n = (all.length / perDay).ceil();
      bundles = [
        for (var d = 1; d <= n; d++) L0Bundle('part$d', '', '', [for (final x in all.skip((d - 1) * perDay).take(perDay)) x.id]),
      ];
      _sizes = [for (final b in bundles) b.ids.length];
      return all;
    }
    bundles = kept;
    _sizes = sizes;
    return out;
  }

  static int _start(int n) => _sizes.take(n - 1).fold<int>(0, (a, b) => a + b);
  static L0Bundle? bundleOf(int n) => n >= 1 && n <= bundles.length ? bundles[n - 1] : null;

  /// 묶음 기록 열쇠(묶음 id). 표가 없으면 「part<n>」.
  static String idOf(int n) => bundleOf(n)?.id ?? 'part$n';

  /// 묶음 이름(상황). 표가 없으면 「n묶음」.
  static String titleOf(int n) {
    final t = bundleOf(n)?.title ?? '';
    return t.isEmpty ? trf('{0}묶음', [n]) : tr(t);
  }

  static List<L0Item> parse(String raw) => [
        for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
          for (final x in (s as Map<String, dynamic>)['sentences'] as List)
            L0Item(x['id'] as String, x['hu'] as String, x['rd'] as String? ?? '', x['ko'] as String? ?? ''),
      ];

  /// 묶음 수(n = 1…dayCount). 이름은 옛 「일차」 때 그대로 둔다.
  static int dayCount(List<L0Item> all) => _sizes.length;
  static List<L0Item> newOf(List<L0Item> all, int n) => n < 1 || n > _sizes.length ? const [] : all.skip(_start(n)).take(_sizes[n - 1]).toList();
  static List<L0Item> reviewOf(List<L0Item> all, int n) => all.take(_start(n.clamp(1, _sizes.length + 1))).toList();

  /// 누적 복습 안내(사용자 원문 2026-11-25, 베트남어앱과 같은 흐름).
  /// 고비를 묶음 수로(ko·hi 와 같은 문구): 8묶음 ≈ 100문장, 17묶음 ≈ 200문장.
  static String message(int n) {
    if (n >= 17) return tr('놀랍지 않나요? 하루 10~20분으로 여기까지 배운 문장을 80% 이상 말할 수 있어요.');
    if (n >= 9) return tr('계속 복습하면 80%가 돼요.');
    if (n >= 8) return tr('여덟 묶음을 채웠어요. 달성률이 50% 이상 올라갈 거예요.');
    return tr('달성률이 10%가 나와도 괜찮아요. 믿고 묶음마다 누적 복습해 보세요.');
  }

  static int rate(Set<String> known, List<L0Item> items) =>
      items.isEmpty ? 0 : (items.where((x) => known.contains(x.id)).length * 100 / items.length).round();
}

/// 칭찬 — 달성률 10% 고지마다, 그리고 얼마 만에 오든. 꾸짖는 말은 없다.
class L0Cheer {
  static int step(int pct) => pct ~/ 10 * 10;
  static String? rate(int best, int pct) {
    final s = step(pct);
    if (s <= best || s == 0) return null;
    if (s >= 100) return tr('🏆 달성률 100%! 전부 말했어요. 정말 대단해요!');
    if (s >= 80) return trf('🎉 달성률 {0}% 달성! 목표였던 80%를 넘었어요!', [s]);
    if (s >= 50) return trf('🎉 달성률 {0}% 달성! 절반을 넘었어요. 입에 붙기 시작했어요.', [s]);
    if (s >= 20) return trf('👏 달성률 {0}% 달성! 지난번보다 더 많이 말했어요.', [s]);
    return tr('👏 달성률 10% 달성! 첫 고지를 넘었어요. 이대로만 하면 돼요.');
  }

  /// 지난번 복습한 날과 오늘 사이([gap]일, 처음이면 null).
  static String gap(int? gap, int streak) {
    if (gap == null) return tr('🌱 첫 복습을 해냈어요. 시작이 제일 어려운 거예요!');
    if (gap <= 0) return tr('💪 오늘 또 했어요! 한 번 더 한 만큼 입에 더 붙어요.');
    if (gap == 1) return trf('🔥 {0}일째 매일 하고 있어요. 최고예요!', [streak]);
    if (gap <= 3) return tr('👍 3일 안에 돌아왔어요. 잊기 전에 딱 맞춰 왔어요!');
    if (gap <= 7) return tr('😊 일주일 안에 돌아왔어요. 다시 온 게 제일 잘한 거예요!');
    return tr('🤗 다시 돌아왔어요! 돌아온 것만으로 충분히 잘했어요.');
  }

  static String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 복습 한 번을 기록하고 칭찬 줄들을 돌려준다.
  static Future<List<String>> record(int pct, {DateTime? now}) async {
    final p = await Prefs.getInstance();
    final today = now ?? DateTime.now();
    final last = DateTime.tryParse(p.getString('l0_last_v1') ?? '');
    final g = last == null ? null : DateTime(today.year, today.month, today.day).difference(DateTime(last.year, last.month, last.day)).inDays;
    var streak = p.getInt('l0_streak_v1') ?? 0;
    streak = g == null ? 1 : g == 0 ? (streak < 1 ? 1 : streak) : g == 1 ? streak + 1 : 1;
    final best = p.getInt('l0_best_v1') ?? 0;
    final r = rate(best, pct);
    await p.setString('l0_last_v1', _day(today));
    await p.setInt('l0_streak_v1', streak);
    if (step(pct) > best) await p.setInt('l0_best_v1', step(pct));
    return [?r, gap(g, streak)];
  }

  static Future<int> streak() async => (await Prefs.getInstance()).getInt('l0_streak_v1') ?? 0;
}

/// 기록 — 말할 수 있는 문장(문장 번호), 문장을 본 묶음, 누적 복습을 마친 묶음(묶음 id).
/// 옛 「하루 20문장」 기록(`l0_days_v1`·`l0_reviewed_v1`, 일차 번호)은 지우지 않고, 처음 한 번 [migrate] 가 묶음 기록으로 옮긴다.
class L0Progress {
  static const _known = 'l0_known_v1', _days = 'l0_bundle_seen_v1', _reviewed = 'l0_bundle_rev_v1';
  static const _oldDays = 'l0_days_v1', _oldReviewed = 'l0_reviewed_v1', _migrated = 'l0_bundle_mig_v1';
  static Future<Set<String>> _get(String k) async => ((await Prefs.getInstance()).getStringList(k) ?? const []).toSet();
  static Future<Set<String>> known() => _get(_known);
  static Future<Set<String>> days() => _get(_days);
  static Future<Set<String>> reviewed() => _get(_reviewed);
  static Future<void> _add(String k, String v) async {
    final p = await Prefs.getInstance();
    await p.setStringList(k, ({...?p.getStringList(k), v}).toList());
  }

  static Future<void> markDay(int n) => _add(_days, L0Data.idOf(n));
  static Future<void> markReviewed(int n) => _add(_reviewed, L0Data.idOf(n));

  /// 옛 일차 기록 → 묶음 기록(한 번만, ko·hi 와 같은 규칙). [fileOrder] = 문장 파일 차례(옛 N일차 = 20개씩 N번째).
  static Future<void> migrate(List<L0Item> fileOrder, List<L0Bundle> table, {int oldPerDay = 20}) async {
    final p = await Prefs.getInstance();
    if (p.getBool(_migrated) ?? false) return;
    final oldDays = (p.getStringList(_oldDays) ?? const []).map(int.tryParse).whereType<int>().toSet();
    final oldRev = (p.getStringList(_oldReviewed) ?? const []).map(int.tryParse).whereType<int>();
    if (oldDays.isNotEmpty || oldRev.isNotEmpty) {
      final idx = {for (final (i, x) in fileOrder.indexed) x.id: i};
      final revEnd = (oldRev.isEmpty ? 1 : oldRev.reduce(math.max)) - 1; // 옛 d일차 복습 = 앞 (d-1)일치
      bool seenAt(String id) => idx[id] != null && oldDays.contains(idx[id]! ~/ oldPerDay + 1);
      bool revAt(String id) => idx[id] != null && idx[id]! < revEnd * oldPerDay;
      final seen = {...?p.getStringList(_days)}, rev = {...?p.getStringList(_reviewed)};
      final before = <String>[];
      for (final b in table) {
        if (b.ids.isNotEmpty && b.ids.every(seenAt)) seen.add(b.id);
        if (before.isNotEmpty && before.every(revAt)) rev.add(b.id);
        before.addAll(b.ids);
      }
      await p.setStringList(_days, seen.toList());
      await p.setStringList(_reviewed, rev.toList());
    }
    await p.setBool(_migrated, true);
  }
  static Future<void> setKnown(String id, bool ok) async {
    final p = await Prefs.getInstance();
    final s = (p.getStringList(_known) ?? const []).toSet();
    ok ? s.add(id) : s.remove(id);
    await p.setStringList(_known, s.toList());
  }
}

const _green = AppColors.matcha;
const _greenBg = Color(0xFFE2F5EC);

/// 달성률 막대 — 왼쪽 「달성률」, 가운데 막대, 오른쪽 %.
class L0Meter extends StatelessWidget {
  final int pct;
  const L0Meter(this.pct, {super.key});
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(tr('달성률'), style: const TextStyle(fontSize: 12.5, color: AppColors.muted, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(value: pct / 100, minHeight: 10, backgroundColor: AppColors.line, color: _green),
          ),
        ),
        const SizedBox(width: 10),
        Text('$pct%', key: const ValueKey('l0-rate'), style: const TextStyle(fontSize: 14, color: AppColors.sumi, fontWeight: FontWeight.w800)),
      ]);
}

/// 첫 화면 — 날짜 목록.
class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> with ScriptReload {
  @override
  void onScript() => _load();

  List<L0Item>? _all;
  Set<String> _known = {}, _days = {}, _rev = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final k = await L0Progress.known(), d = await L0Progress.days(), r = await L0Progress.reviewed();
    if (!mounted) return;
    setState(() {
      _all = all;
      _known = k;
      _days = d;
      _rev = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(tr('L0 자주 쓰는 문장'))),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(trf('{0}문장 · 상황 {1}묶음', [all.length, L0Data.dayCount(all)]), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  const SizedBox(height: 4),
                  Text(tr('헝가리 사람들이 가장 많이 쓰는 문장이에요. 한 묶음 12문장 안팎, 둘째 묶음부터는 앞 묶음 문장을 먼저 누적 복습해요. 처음엔 달성률이 10%여도 괜찮아요 — 묶음을 채워 갈수록 올라가요.'),
                      style: const TextStyle(fontSize: 13.5, color: AppColors.sumiLight, height: 1.5)),
                  const SizedBox(height: 10),
                  L0Meter(L0Data.rate(_known, all)),
                  const SizedBox(height: 10),
                  Builder(builder: (context) {
                    final seen = [
                      for (var d = 1; d <= L0Data.dayCount(all); d++)
                        if (_days.contains(L0Data.idOf(d))) ...L0Data.newOf(all, d),
                    ];
                    return SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const ValueKey('l0-review-all'),
                        onPressed: seen.isEmpty
                            ? null
                            : () async {
                                await openFull(context, (_) => L0ReviewScreen(day: 0, items: seen));
                                _load();
                              },
                        icon: const Icon(Icons.style_rounded, size: 18),
                        label: Text(seen.isEmpty ? tr('복습 — 첫 묶음을 먼저 열어 보세요') : trf('복습 · 플래시카드 {0}문장', [seen.length])),
                      ),
                    );
                  }),
                ]),
              ),
              if (L0Data.bundles.any((b) => b.place.isNotEmpty)) ...[
                const SizedBox(height: 12),
                _map(all),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                  child: Text(tr('장소를 누르면 그곳의 상황이 펼쳐져요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                child: Text(tr('상황 목록 · 위에서부터 차례로'), style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
              for (var d = 1; d <= L0Data.dayCount(all); d++) _dayRow(all, d),
            ]),
    );
  }

  bool _done(int n) => _days.contains(L0Data.idOf(n)) && (n == 1 || _rev.contains(L0Data.idOf(n)));

  /// 동네 지도 — 장소 핀 = 그곳의 상황 묶음들. 핀 위 숫자 = 끝낸 묶음 / 묶음 수. 핀을 누르면 그 장소의 묶음 목록.
  Widget _map(List<L0Item> all) => FutureBuilder<List<L0Place>>(
        future: L0Place.load(),
        builder: (context, snap) {
          final at = <String, List<int>>{};
          for (var n = 1; n <= L0Data.bundles.length; n++) {
            (at[L0Data.bundles[n - 1].place] ??= []).add(n);
          }
          final places = [for (final p in snap.data ?? const <L0Place>[]) if (at.containsKey(p.id)) p];
          return L0PlaceMap(
            key: const ValueKey('l0-map'),
            places: places,
            total: {for (final p in places) p.id: at[p.id]!.length},
            done: {for (final p in places) p.id: at[p.id]!.where(_done).length},
            onTap: (p) => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              isScrollControlled: true,
              backgroundColor: AppColors.washi,
              builder: (sheet) => SafeArea(
                child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Text(p.emoji, style: const TextStyle(fontSize: 26)),
                      const SizedBox(width: 10),
                      Expanded(child: Text(trf('{0} · 상황 {1}개', [tr(p.name), at[p.id]!.length]), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi))),
                    ]),
                  ),
                  for (final n in at[p.id]!) _dayRow(all, n, before: () => Navigator.pop(sheet)),
                ]),
              ),
            ),
          );
        },
      );

  Widget _dayRow(List<L0Item> all, int d, {VoidCallback? before}) {
    final done = _done(d);
    final nw = L0Data.newOf(all, d);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.washi,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
        child: InkWell(
          key: before == null ? ValueKey('l0-day-$d') : ValueKey('l0-map-day-$d'),
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            before?.call();
            await openPane(context, (_) => L0DayScreen(day: d));
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: done ? _greenBg : AppColors.washiDeep, borderRadius: BorderRadius.circular(11)),
                child: done ? const Icon(Icons.check_rounded, color: _green) : Text('$d', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.sumi, fontSize: 16)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(L0Data.titleOf(d), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  Text(d == 1 ? trf('새 문장 {0}개', [nw.length]) : trf('누적 복습 {0}문장 → 새 문장 {1}개', [L0Data.reviewOf(all, d).length, nw.length]),
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                ]),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
        ),
      ),
    );
  }
}

/// 상황 묶음 하나 — (둘째 묶음부터) 누적 복습 상자가 맨 위, 그 아래 새 문장. [day] = 묶음 차례(1부터, 열람 기록 `l0/day<N>`).
class L0DayScreen extends StatefulWidget {
  final int day;
  const L0DayScreen({super.key, required this.day});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;
  Set<String> _known = {}, _rev = {};

  @override
  void initState() {
    super.initState();
    _load();
    L0Progress.markDay(widget.day);
    Usage.l0Day(widget.day);
  }

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final k = await L0Progress.known(), r = await L0Progress.reviewed();
    if (!mounted) return;
    setState(() {
      _all = all;
      _known = k;
      _rev = r;
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all, d = widget.day;
    if (all == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final nw = L0Data.newOf(all, d), prev = L0Data.reviewOf(all, d);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(L0Data.titleOf(d)), actions: const [KoReadingToggleAction()]),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
        if (prev.isNotEmpty)
          Container(
            key: const ValueKey('l0-review-box'),
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: _greenBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: _green)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(tr('누적 복습'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
                  decoration: BoxDecoration(color: _green, borderRadius: BorderRadius.circular(99)),
                  child: Text(tr('필수'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
                ),
                const Spacer(),
                if (_rev.contains(L0Data.idOf(d))) const Icon(Icons.check_circle_rounded, color: _green, size: 20),
              ]),
              const SizedBox(height: 6),
              Text(L0Data.message(d), style: const TextStyle(fontSize: 13.5, color: AppColors.sumi, height: 1.5)),
              const SizedBox(height: 10),
              L0Meter(L0Data.rate(_known, prev)),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('l0-review-start'),
                  style: FilledButton.styleFrom(backgroundColor: _green),
                  onPressed: () async {
                    await openFull(context, (_) => L0ReviewScreen(day: d, items: prev));
                    _load();
                  },
                  child: Text(trf('지금까지 배운 {0}문장 다시 말해 보기', [prev.length])),
                ),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Row(children: [
            Expanded(child: Text(trf('새 문장 {0}개 · 누르면 들려요', [nw.length]), style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w700))),
            OutlinedButton.icon(
              key: const ValueKey('l0-day-review'),
              onPressed: () async {
                await openFull(context, (_) => L0ReviewScreen(day: 0, items: nw));
                _load();
              },
              icon: const Icon(Icons.style_rounded, size: 18),
              label: Text(tr('복습')),
            ),
          ]),
        ),
        for (var i = 0; i < nw.length; i++) L0Card(nw[i], n: L0Data.reviewOf(all, d).length + i + 1),
      ]),
    );
  }
}

/// 문장 카드 — 문장·독음·뜻. 누르면 들린다(녹음이 없어 기기 TTS).
class L0Card extends StatelessWidget {
  final L0Item item;
  final int n;
  const L0Card(this.item, {super.key, required this.n});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppColors.washi,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.line)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => speakPhrase(item.hu),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: 30, child: Text('$n', style: const TextStyle(fontSize: 11.5, color: AppColors.muted))),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.hu, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.3)),
                    if (item.rd.isNotEmpty) KoReadingText(item.rd, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.sumiLight)),
                    Text(item.ko, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.ai)),
                  ]),
                ),
                const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.volume_up, color: AppColors.beni, size: 20)),
              ]),
            ),
          ),
        ),
      );
}

/// 누적 복습 — 한국어 뜻을 보고 말해 본 뒤 답을 열고 스스로 고른다. 끝나면 달성률.
class L0ReviewScreen extends StatefulWidget {
  final int day;
  final List<L0Item> items;
  const L0ReviewScreen({super.key, required this.day, required this.items});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  late final List<L0Item> _q = [...widget.items]..shuffle();
  int _i = 0, _ok = 0;
  List<String> _cheer = const [];
  bool _open = false, _know = false;

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _next({bool finish = false}) async {
    await L0Progress.setKnown(_q[_i].id, _know);
    if (_know) _ok++;
    final end = finish || _i + 1 >= _q.length;
    if (end) {
      if (widget.day > 0) await L0Progress.markReviewed(widget.day);
      _cheer = await L0Cheer.record((_ok * 100 / _q.length).round());
    }
    if (!mounted) return;
    setState(() {
      _i = end ? _q.length : _i + 1;
      _open = false;
      _know = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _i >= _q.length;
    final name = widget.day > 0 ? tr('누적 복습') : tr('복습');
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(title: Text(done ? trf('{0} 끝', [name]) : '$name ${_i + 1} / ${_q.length}')),
      body: SafeArea(
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 20), child: done ? _result() : _card(_q[_i])),
      ),
    );
  }

  Widget _result() {
    final pct = (_ok * 100 / _q.length).round();
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Text(trf('{0}문장 중 {1}문장을 알아요', [_q.length, _ok]), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
      const SizedBox(height: 16),
      L0Meter(pct),
      const SizedBox(height: 14),
      for (final c in _cheer)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: _greenBg, borderRadius: BorderRadius.circular(12)),
          child: Text(c, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: AppColors.sumi, height: 1.4)),
        ),
      const SizedBox(height: 8),
      Text(L0Data.message(widget.day > 0 ? widget.day : 2), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.sumiLight, height: 1.5)),
      const SizedBox(height: 24),
      FilledButton(
        key: const ValueKey('l0-review-done'),
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.day > 0 ? tr('새 문장 보러 가기') : tr('닫기')),
      ),
    ]);
  }

  Widget _card(L0Item x) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LinearProgressIndicator(value: _i / _q.length, minHeight: 4, color: _green, backgroundColor: AppColors.line),
        const SizedBox(height: 16),
        Expanded(
          child: Material(
            key: const ValueKey('l0-flashcard'),
            color: AppColors.washiDeep,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppColors.line)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                setState(() => _open = !_open);
                if (_open) speakPhrase(x.hu);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(x.ko, key: const ValueKey('l0-q-ko'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                  const SizedBox(height: 6),
                  Text(tr('헝가리어로 말해 보세요'), style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                  const SizedBox(height: 18),
                  if (_open) ...[
                    Text(x.hu, key: const ValueKey('l0-q-hu'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _green)),
                    if (x.rd.isNotEmpty) KoReadingText(x.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.sumiLight)),
                    IconButton(onPressed: () => speakPhrase(x.hu), icon: const Icon(Icons.volume_up_rounded), tooltip: tr('다시 듣기')),
                  ] else
                    Text(tr('카드를 누르면 뒤집혀요'), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        // 아는 문장만 체크한다 — 체크하지 않은 문장은 그냥 넘어간다
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              key: const ValueKey('l0-know'),
              style: FilledButton.styleFrom(backgroundColor: _know ? _green : AppColors.washiDeep, foregroundColor: _know ? Colors.white : AppColors.sumi),
              onPressed: () => setState(() => _know = !_know),
              icon: Icon(_know ? Icons.check_circle_rounded : Icons.circle_outlined, size: 20),
              label: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(tr('아는 문장'))),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              key: const ValueKey('l0-next'),
              onPressed: () => _next(),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(_i + 1 >= _q.length ? tr('달성률 보기') : tr('다음'))),
            ),
          ),
        ]),
        if (_i + 1 < _q.length)
          TextButton(key: const ValueKey('l0-rate-now'), onPressed: () => _next(finish: true), child: Text(tr('여기까지 하고 달성률 보기'))),
      ]);
}
