import 'dart:convert';
import '../../core/embed_env.dart';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../core/prefs.dart';

import 'app_database.dart';

class SeedLoader {
  /// 번들 `assets/data/version.json` 의 `db`(업데이트 번호)와 저장된 번호가 다르면 DB 를 다시 채운다(사용자 지시 2026-11-04, 일본어앱과 같음).
  /// 데이터를 바꿀 때 version.json 의 번호만 올린다. 다시 채워도 회화 학습 기록은 같은 문장에 남는다([_reseedTurns]).
  static const _kDbVersion = 'db_version';
  static const _kOldSeeded = 'db_seeded_v2'; // 옛 키 — 이미 v2 로 채운 기기는 번호 2 로 본다(학습 기록 보존)

  final AppDatabase db;
  SeedLoader(this.db);

  Future<void> seedIfNeeded() async {
    final prefs = await Prefs.getInstance();
    final bundled = await bundledVersion();
    if (prefs.getInt(_kDbVersion) == null && prefs.getBool(_kOldSeeded) == true) await prefs.setInt(_kDbVersion, 2);
    if (prefs.getInt(_kDbVersion) == bundled) return;

    await _seedWords();
    await _seedVerbs();
    await _seedTurns();

    await prefs.setInt(_kDbVersion, bundled);
  }

  static Future<int> bundledVersion() async {
    try {
      final j = json.decode(await rootBundle.loadString(assetPath('assets/data/version.json'))) as Map<String, dynamic>;
      return (j['db'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  static String? _s(dynamic v) {
    final t = '$v'.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _seedWords() async {
    final String raw;
    try {
      raw = await rootBundle.loadString(assetPath('assets/data/freq/lang_es_top.csv'));
    } catch (_) {
      return;
    }
    final rows = const CsvToListConverter(eol: '\n').convert(raw);
    final batch = <Insertable<WordRow>>[];
    // header: rank,word,pos,gender,ko,freq,cum_pct,region,cefr
    for (var i = 1; i < rows.length; i++) {
      final row = rows[i];
      if (row.length < 9) continue;
      batch.add(WordsCompanion.insert(
        rank: Value(int.tryParse('${row[0]}') ?? 0),
        word: '${row[1]}',
        pos: Value(_s(row[2])),
        gender: Value(_s(row[3])),
        meaningKo: Value(_s(row[4])),
        freq: Value(double.tryParse('${row[5]}')),
        cumPct: Value(double.tryParse('${row[6]}')),
        region: Value(_s(row[7])),
        cefr: Value(_s(row[8])),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.words, batch));
  }

  Future<void> _seedVerbs() async {
    final Map<String, dynamic> data;
    try {
      final raw = await rootBundle.loadString(assetPath('assets/data/grammar/verbs_core.json'));
      data = json.decode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final verbs = (data['verbs'] as List?) ?? [];
    final batch = <Insertable<VerbRow>>[];
    for (final v in verbs.whereType<Map>()) {
      batch.add(VerbsCompanion.insert(
        infinitive: v['inf'] as String,
        group: v['group'] as String,
        meaningKo: Value(v['ko'] as String?),
        rank: Value(v['rank'] as int?),
        presentJson: Value(v['present'] != null ? json.encode(v['present']) : null),
        preteriteJson: Value(v['preterite'] != null ? json.encode(v['preterite']) : null),
      ));
    }
    await db.batch((b) => b.insertAllOnConflictUpdate(db.verbs, batch));
  }

  /// L1~L3 전체 턴 시딩. 'episodes' 또는 'dialogues' 키 사용.
  Future<void> _seedTurns() async {
    final batch = <Insertable<TurnRow>>[];
    for (final level in ['L1', 'L2', 'L3']) {
      final Map<String, dynamic> data;
      try {
        final raw = await rootBundle.loadString(assetPath('assets/data/dialogues/$level.json'));
        data = json.decode(raw) as Map<String, dynamic>;
      } catch (_) {
        continue;
      }
      final variety = (data['variety'] as String?) ?? 'es_ES';
      final units = (data['episodes'] as List?) ?? (data['dialogues'] as List?) ?? [];
      for (final ep in units) {
        final epMap = ep as Map<String, dynamic>;
        final epId = epMap['id'] as String?;
        final turns = (epMap['turns'] as List?) ?? [];
        for (final t in turns) {
          final m = t as Map<String, dynamic>;
          batch.add(TurnsCompanion.insert(
            level: level,
            variety: Value(variety),
            episodeId: Value(epId),
            num: m['num'] as int,
            speaker: m['speaker'] as String,
            es: m['es'] as String,
            rd: Value(m['rd'] as String?),
            ko: Value(m['ko'] as String?),
            note: Value(m['note'] as String?),
            tagsJson: Value(m['tags'] != null ? json.encode(m['tags']) : null),
          ));
        }
      }
    }
    if (batch.isNotEmpty) {
      await _reseedTurns(batch);
    }
  }

  static String _turnKey(TurnRow t) => '${t.level}/${t.episodeId}/${t.num}';

  /// 말하기 연습에서 통과한 단계(Prefs) — 턴 id 에 묶여 있다.
  static String speakKey(int turnId) => 'speak_best_$turnId';

  /// 턴을 다시 넣으면 id 가 새로 매겨진다. 학습 기록(user_progress)과 말하기 통과 단계를 (단계·편·턴 번호)로 기억했다가
  /// 새 id 에 되붙인다(사용자 결정 2026-12-26). 없어진 턴의 기록만 버린다.
  /// 한 트랜잭션이라 중간에 앱이 꺼지면 옛 턴·옛 기록이 그대로 남는다.
  Future<void> _reseedTurns(List<Insertable<TurnRow>> batch) async {
    final prefs = await Prefs.getInstance();
    final oldSpeakKeys = <String>[];
    await db.transaction(() async {
      final oldTurns = await db.select(db.turns).get();
      final keyOf = {for (final t in oldTurns) t.id: _turnKey(t)};
      final saved = {
        for (final p in await db.select(db.userProgress).get())
          if (keyOf[p.turnId] != null) keyOf[p.turnId]!: p,
      };
      final spoken = <String, int>{};
      for (final t in oldTurns) {
        final best = prefs.getInt(speakKey(t.id));
        if (best == null) continue;
        spoken[_turnKey(t)] = best;
        oldSpeakKeys.add(speakKey(t.id));
      }

      await db.delete(db.userProgress).go();
      await db.delete(db.turns).go();
      await db.batch((b) => b.insertAll(db.turns, batch));
      if (saved.isEmpty && spoken.isEmpty) return;

      final rows = <UserProgressCompanion>[];
      for (final t in await db.select(db.turns).get()) {
        final p = saved[_turnKey(t)];
        if (p != null) rows.add(p.toCompanion(false).copyWith(turnId: Value(t.id)));
        // Prefs 는 트랜잭션 밖이라 새 키를 먼저 적고, 옛 키는 끝난 뒤에 지운다(id 는 다시 쓰이지 않아 겹치지 않는다).
        final best = spoken[_turnKey(t)];
        if (best != null) await prefs.setInt(speakKey(t.id), best);
      }
      await db.batch((b) => b.insertAll(db.userProgress, rows));
    });
    for (final k in oldSpeakKeys) {
      await prefs.remove(k);
    }
  }

  Future<int> turnCount() => db.turns.count().getSingle();
  Future<int> verbCount() => db.verbs.count().getSingle();
  Future<int> wordCount() => db.words.count().getSingle();
}
