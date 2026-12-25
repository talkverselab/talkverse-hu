import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/prefs.dart';
import 'package:hungarian_universe/data/db/app_database.dart';
import 'package:hungarian_universe/data/db/seed_loader.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 자료 번호가 바뀌어 회화 턴을 다시 넣어도 학습 기록은 같은 문장에 남아야 한다(사용자 결정 2026-12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late SeedLoader seed;
  late Prefs prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await Prefs.getInstance();
    await prefs.clear();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    seed = SeedLoader(db);
    await seed.seedIfNeeded();
  });
  tearDown(() => db.close());

  Future<void> learn(int turnId) => db.into(db.userProgress).insert(UserProgressCompanion.insert(
        turnId: Value(turnId),
        learned: const Value(true),
        favorite: const Value(true),
        lastReviewed: Value(DateTime(2026, 12, 1)),
        reviewCount: const Value(5),
      ));

  test('다시 채워도 배운 문장·즐겨찾기·복습·말하기 단계가 같은 턴에 남는다', () async {
    final turns = await db.select(db.turns).get();
    final t = turns[11];
    await learn(t.id);
    await prefs.setInt(SeedLoader.speakKey(t.id), 3);
    await prefs.setInt('db_version', -1);
    await seed.seedIfNeeded();

    final after = await db.select(db.turns).get();
    expect(after.length, turns.length);
    final same = after.singleWhere((r) => r.level == t.level && r.episodeId == t.episodeId && r.num == t.num);
    expect(same.id, isNot(t.id), reason: '턴 id 가 새로 매겨진 상황이어야 뜻이 있는 시험');
    final p = (await db.select(db.userProgress).get()).single;
    expect(p.turnId, same.id);
    expect(p.learned, isTrue);
    expect(p.favorite, isTrue);
    expect(p.reviewCount, 5);
    expect(p.lastReviewed, DateTime(2026, 12, 1));
    expect(prefs.getInt(SeedLoader.speakKey(same.id)), 3);
    expect(prefs.getKeys().where((k) => k.startsWith('speak_best_')).length, 1);
  });

  test('없어진 턴의 기록만 버린다', () async {
    final kept = (await db.select(db.turns).get()).first;
    final gone = await db.into(db.turns).insert(TurnsCompanion.insert(level: 'L1', episodeId: const Value('gone'), num: 1, speaker: 'A', es: 'x'));
    await learn(kept.id);
    await learn(gone);
    await prefs.setInt('db_version', -1);
    await seed.seedIfNeeded();
    final p = (await db.select(db.userProgress).get()).single;
    final t = await (db.select(db.turns)..where((r) => r.id.equals(p.turnId))).getSingle();
    expect((t.episodeId, t.num), (kept.episodeId, kept.num));
  });

  test('도중에 실패하면 옛 턴과 기록이 그대로 남는다', () async {
    final t = (await db.select(db.turns).get())[3];
    await learn(t.id);
    await prefs.setInt(SeedLoader.speakKey(t.id), 2);
    await db.customStatement("CREATE TRIGGER stop BEFORE INSERT ON user_progress BEGIN SELECT RAISE(ABORT, 'stop'); END");
    await prefs.setInt('db_version', -1);
    await expectLater(seed.seedIfNeeded(), throwsA(anything));
    expect((await db.select(db.userProgress).get()).single.turnId, t.id);
    expect(await (db.select(db.turns)..where((r) => r.id.equals(t.id))).getSingleOrNull(), isNotNull);
    expect(prefs.getInt(SeedLoader.speakKey(t.id)), 2);
    expect(prefs.getInt('db_version'), -1, reason: '다음에 켤 때 다시 한다');
  });
}
