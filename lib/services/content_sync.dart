import 'dart:async';
import '../core/embed_env.dart';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/widgets.dart';
import '../core/prefs.dart';
import 'learner_prefs.dart';

/// 그림(장면 컷·단어 그림) 기기 내려받기 + 버전 관리 — 사용자 지시 2026-11-04
/// "앱 시작할 때 로딩하면서 다운로드 받고, 업데이트 번호가 다르면 갱신".
///
/// - 시작 때 매니페스트 둘(단어 그림 `/art/hu/manifest`, 장면 컷 `/art/hu/scene/manifest`)을 받아
///   기기에 맞는 크기(폰 584·512, 태블릿 1168·512)의 파일 목록을 만들고, 그 목록의 `?v=` 해시로 **그림 버전**을 계산한다.
/// - 저장된 버전과 다르면(처음 설치 포함) 로딩 화면(`SyncScreen`)에서 바뀐 파일만 내려받는다(같은 `?v=` 는 건너뜀).
///   먼저 개수·크기를 보여 주고 묻는다. 「나중에」면 받지 않고, 다음에 켤 때도 다시 묻지 않는다(프로필 · 설정에서 이어 받기)
///   — 아직 없는 그림은 네트워크로 바로 보인다.
/// - 파일은 앱 지원 폴더 `art/<키>` 에 두고, 색인 `art/index.json`(키 → v) 으로 관리한다.
/// - 그림을 그리는 쪽은 `artProvider(url)` 로 — 기기에 있으면 파일, 없으면 네트워크.
/// - 회화·단어 DB 버전은 번들 `assets/data/version.json` 의 `db` 번호(SeedLoader 가 비교).
/// - 녹음 음성(회화 턴·자주 쓰는 문장, 2026-12-03): `/art/hu/audio/manifest`. 재생은 `DialogueAudio`.
///   시작을 붙잡지 않도록 목록은 뒤에서 받는다 — 지난번에 받아 둔 목록으로 색인을 먼저 채우고,
///   새 목록은 오는 대로 색인에 반영한다(파일 내려받기는 다음 실행부터, 그 전에는 주소로 바로 재생).
///   목록이 없거나 비었거나 못 받으면 색인이 비고, 앱은 지금까지처럼 기기 TTS 로 읽는다.

/// 녹음 음성 한 줄. key 는 `?v=` 포함, text = 그 음성이 읽는 본문.
class AudioLine {
  final String key;
  final int ms;
  final String text;
  const AudioLine(this.key, this.ms, this.text);
}

class SyncProgress {
  final String phase; // idle | manifest | download | done | offline
  final int done, total;
  final bool running;
  const SyncProgress(this.phase, this.done, this.total, this.running);
  double get ratio => total == 0 ? 0 : done / total;
}

class ContentSync {
  ContentSync._();
  static final ContentSync instance = ContentSync._();

  static const wordsManifestUrl = 'https://auth.talkverse.uk/art/hu/manifest';
  static const sceneManifestUrl = 'https://auth.talkverse.uk/art/hu/scene/manifest';
  /// 녹음 음성 목록. 아직 없거나 실패해도 그림 동기화는 그대로 간다.
  static const audioManifestUrl = 'https://auth.talkverse.uk/art/hu/audio/manifest';
  static const _prefAudio = 'art_audio_manifest_v1';
  static const _prefVersion = 'art_version_v1';
  static const _prefScene = 'art_scene_manifest_v1';
  static const _prefLater = 'art_later_v1'; // 「나중에」를 고름 — 다 받으면 지운다
  static const _concurrency = 6;

  final ValueNotifier<SyncProgress> progress = ValueNotifier(const SyncProgress('idle', 0, 0, false));
  Directory? _dir;
  final Map<String, String> _index = {}; // 키(?v 뺀 것) → v
  final Map<String, String> _wanted = {}; // 키 → v (이번 버전 목록)
  String _base = 'https://auth.talkverse.uk/art';
  String? _wantedVersion;
  bool _large = false;
  bool _cancel = false;
  Map<String, Map<int, String>> sceneIndex = {}; // 편id → {컷 → 키(?v 포함)} — ArtService 가 네트워크 전에 본다
  Map<String, Map<int, Map<String, AudioLine>>> audioIndex = {}; // 편id → {턴 → {m|f → 음성}} — 바뀌면 새 맵으로 갈아 끼운다
  String get base => _base;

  /// 시작 때 한 번. 색인을 읽고 매니페스트를 받아 "받을 게 있는지"를 돌려준다(오프라인이면 false).
  Future<bool> init({bool large = false}) async {
    _large = large;
    try {
      _dir = Directory('${await dataDir()}/art'); // 통합 앱에서도 언어마다 따로(Application Support/hu/art)
      if (!await _dir!.exists()) await _dir!.create(recursive: true);
      final f = File('${_dir!.path}/index.json');
      if (await f.exists()) _index.addAll((json.decode(await f.readAsString()) as Map).cast<String, String>());
    } catch (e) {
      debugPrint('ContentSync: 색인 읽기 실패 $e');
    }
    final prefs = await Prefs.getInstance();
    // 저장된 장면 매니페스트가 있으면 먼저 색인으로(오프라인 대비)
    final cachedScene = prefs.getString(_prefScene);
    if (cachedScene != null) _applyScene(cachedScene);
    final cachedAudio = prefs.getString(_prefAudio);
    if (cachedAudio != null) _applyAudio(cachedAudio);
    unawaited(_refreshAudio(prefs)); // 기다리지 않는다 — 실패해도 조용히 지나간다
    progress.value = const SyncProgress('manifest', 0, 0, true);
    final ok = await _fetchManifests(prefs);
    if (!ok) {
      progress.value = const SyncProgress('offline', 0, 0, false);
      return false;
    }
    final missing = _wanted.entries.where((e) => _index[e.key] != e.value).length;
    final stored = prefs.getString(_prefVersion);
    final need = missing > 0 && stored != _wantedVersion;
    progress.value = SyncProgress(need ? 'download' : 'done', _wanted.length - missing, _wanted.length, false);
    if (!need && stored != _wantedVersion) await prefs.setString(_prefVersion, _wantedVersion!);
    return need && prefs.getString(_prefLater) == null;
  }

  /// 「나중에」·「그만 받고 앱 열기」 — 받기를 멈추고, 다음에 켤 때 내려받기 화면을 띄우지 않는다.
  Future<void> later() async {
    cancel();
    await (await Prefs.getInstance()).setString(_prefLater, '1');
  }

  Future<bool> _fetchManifests(Prefs prefs) async {
    try {
      // 둘을 함께 받는다(차례로 받으면 그만큼 시작이 늦다)
      final (w, s) = await (_get(wordsManifestUrl), _get(sceneManifestUrl)).wait;
      if (w == null || s == null) return false;
      _wanted.clear();
      final wj = json.decode(w) as Map<String, dynamic>;
      _base = (wj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      for (final it in (wj['items'] as List? ?? const [])) {
        final k = (it as Map)['key_512'] as String?;
        if (k != null) _put(k);
      }
      _applyScene(s);
      await prefs.setString(_prefScene, s);
      // _wanted 를 비웠으니 받아 둔 음성 목록으로 다시 채운다(새 목록은 _refreshAudio 가 뒤에서)
      final a = prefs.getString(_prefAudio);
      if (a != null) _applyAudio(a);
      // 판 번호는 두 성별 음성을 다 넣어 센다 — 학습자 성별을 바꿔도 새 판이 아니다(다시 묻지 않는다, uk 12-25 23:50)
      final keys = {
        for (final e in _wanted.entries) '${e.key}@${e.value}',
        for (final ep in audioIndex.values)
          for (final t in ep.values)
            for (final l in t.values) l.key.replaceFirst('?v=', '@'),
      }.toList()..sort();
      _wantedVersion = sha1.convert(utf8.encode(keys.join('\n'))).toString().substring(0, 16);
      return true;
    } catch (e) {
      debugPrint('ContentSync: 매니페스트 실패 $e');
      return false;
    }
  }

  /// 음성 목록을 뒤에서 받아 색인에 반영하고 저장한다. 404·시간 초과·깨진 JSON 은 지난 목록(없으면 빈 색인) 그대로.
  Future<void> _refreshAudio(Prefs prefs) async {
    try {
      final a = await _get(audioManifestUrl);
      if (a == null || a == prefs.getString(_prefAudio)) return;
      if (_applyAudio(a, wanted: false)) await prefs.setString(_prefAudio, a);
    } catch (e) {
      debugPrint('ContentSync: 음성 매니페스트 없음 $e');
    }
  }

  /// 음성 목록 본문 → 색인(없는 칸·모르는 모양의 줄은 건너뜀). 테스트에서도 쓴다.
  @visibleForTesting
  static Map<String, Map<int, Map<String, AudioLine>>> parseAudio(String body) {
    final aj = json.decode(body) as Map<String, dynamic>;
    final idx = <String, Map<int, Map<String, AudioLine>>>{};
    for (final it in (aj['items'] as List? ?? const [])) {
      if (it is! Map) continue;
      final ep = it['episode'], k = it['key'], voice = it['voice'], turn = it['turn'], text = it['text'];
      if (ep is! String || k is! String || voice is! String || turn is! int || text is! String) continue;
      idx.putIfAbsent(ep, () => {}).putIfAbsent(turn, () => {})[voice] = AudioLine(k, (it['ms'] as num?)?.toInt() ?? 0, text);
    }
    return idx;
  }

  /// 음성 목록 → 색인 + ([wanted] 면) 받을 목록(학습자 성별 판만 — 다른 판은 주소로 바로 재생).
  bool _applyAudio(String body, {bool wanted = true}) {
    try {
      final idx = parseAudio(body);
      if (wanted) {
        final mine = LearnerPrefs.isFemale ? 'f' : 'm';
        for (final ep in idx.values) {
          for (final t in ep.values) {
            final l = t[mine] ?? t.values.firstOrNull;
            if (l != null) _put(l.key);
          }
        }
      }
      audioIndex = idx;
      return true;
    } catch (e) {
      debugPrint('ContentSync: 음성 매니페스트 해석 실패 $e');
      return false;
    }
  }

  void _applyScene(String body) {
    try {
      final sj = json.decode(body) as Map<String, dynamic>;
      _base = (sj['base'] as String? ?? _base).replaceAll(RegExp(r'/$'), '');
      final idx = <String, Map<int, String>>{};
      for (final it in (sj['items'] as List? ?? const [])) {
        final m = it as Map<String, dynamic>;
        final k = (_large ? m['key_1168'] : m['key_584']) as String? ?? m['key_1168'] as String?;
        final ep = m['episode'] as String?;
        final cut = m['cut'];
        if (k == null || ep == null || cut is! int) continue;
        idx.putIfAbsent(ep, () => {})[cut] = k;
        _put(k);
      }
      sceneIndex = idx;
    } catch (e) {
      debugPrint('ContentSync: 장면 매니페스트 해석 실패 $e');
    }
  }

  void _put(String keyWithV) {
    final i = keyWithV.indexOf('?v=');
    final key = i < 0 ? keyWithV : keyWithV.substring(0, i);
    final v = i < 0 ? '0' : keyWithV.substring(i + 3);
    _wanted[key] = v;
  }

  /// 모자란 파일을 내려받는다(여러 번 불러도 한 번만 돈다). 끝나면 버전을 저장.
  Future<void>? _running;
  Future<void> download() async {
    // 멈추는 중(받던 파일을 마저 끝내는 중)이면 그것이 끝난 뒤 새로 시작한다 — 기다리는 사이 또 멈췄으면 시작하지 않는다
    final stops = _stops;
    if (_running != null && _cancel) await _running;
    if (stops != _stops) return;
    await (_running ??= _download().whenComplete(() => _running = null));
  }

  Future<void> _download() async {
    _cancel = false;
    final todo = _wanted.entries.where((e) => _index[e.key] != e.value).toList();
    var done = _wanted.length - todo.length;
    progress.value = SyncProgress('download', done, _wanted.length, true);
    final q = List.of(todo);
    var since = 0;
    Future<void> worker() async {
      while (q.isNotEmpty && !_cancel) {
        final e = q.removeAt(0);
        if (await _fetchFile(e.key, e.value)) {
          _index[e.key] = e.value;
          since++;
        }
        done++;
        progress.value = SyncProgress('download', done, _wanted.length, true);
        if (since >= 20) {
          since = 0;
          await _saveIndex();
        }
      }
    }
    await Future.wait([for (var i = 0; i < _concurrency; i++) worker()]);
    await _saveIndex();
    final left = _wanted.entries.where((e) => _index[e.key] != e.value).length;
    if (left == 0 && _wantedVersion != null) {
      final prefs = await Prefs.getInstance();
      await prefs.setString(_prefVersion, _wantedVersion!);
      await prefs.remove(_prefLater);
    }
    progress.value = SyncProgress(left == 0 ? 'done' : 'download', _wanted.length - left, _wanted.length, false);
  }

  int _stops = 0; // 멈춘 횟수
  void cancel() {
    _stops++;
    _cancel = true;
  }

  Future<bool> _fetchFile(String key, String v) async {
    try {
      final f = File('${_dir!.path}/$key');
      await f.parent.create(recursive: true);
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
      try {
        final req = await client.getUrl(Uri.parse('$_base/$key${v == '0' ? '' : '?v=$v'}'));
        req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-hu/0.1');
        final res = await req.close().timeout(const Duration(seconds: 40));
        if (res.statusCode != 200) return false;
        final tmp = File('${f.path}.part');
        final sink = tmp.openWrite();
        await res.pipe(sink);
        await tmp.rename(f.path);
        return true;
      } finally {
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('ContentSync: 받기 실패 $key $e');
      return false;
    }
  }

  Future<void> _saveIndex() async {
    try {
      await File('${_dir!.path}/index.json').writeAsString(json.encode(_index), flush: true);
    } catch (_) {}
  }

  /// 그림 주소(또는 키) → 기기 파일이 있으면 FileImage, 없으면 NetworkImage.
  ImageProvider provider(String url) {
    final f = localFile(url);
    return f != null ? FileImage(f) : NetworkImage(url);
  }

  File? localFile(String url) {
    if (_dir == null) return null;
    var key = url;
    if (key.startsWith(_base)) key = key.substring(_base.length);
    final i = key.indexOf('?v=');
    final v = i < 0 ? '0' : key.substring(i + 3);
    if (i >= 0) key = key.substring(0, i);
    key = key.replaceFirst(RegExp(r'^/'), '');
    if (_index[key] != v) return null;
    final f = File('${_dir!.path}/$key');
    return f.existsSync() ? f : null;
  }

  Future<String?> _get(String url) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.userAgentHeader, 'talkverse-hu/0.1');
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      return await res.transform(utf8.decoder).join();
    } finally {
      client.close(force: true);
    }
  }

  /// 아직 받지 않은 그림 수·대략 크기(MB) — 묻는 화면·설정 안내용. 다 받았거나 목록을 모르면 (0, 0).
  (int, int) get estimate {
    final keys = [for (final e in _wanted.entries) if (_index[e.key] != e.value) e.key];
    final n = keys.length;
    final cuts = keys.where((k) => k.startsWith('scene/')).length;
    final aud = keys.where((k) => k.startsWith('audio/')).length;
    final kb = cuts * (_large ? 95 : 37) + aud * 42 + (n - cuts - aud) * 18; // 그림은 서버 파일 전부 재어 본 평균(12-25), 음성은 아직 없어 어림값
    final mb = n == 0 ? 0 : (kb / 1024).ceil();
    return (n, mb);
  }
}

/// 그림 주소 → 기기 파일 우선 ImageProvider(모든 Image.network 자리에서 쓴다).
ImageProvider artProvider(String url) => ContentSync.instance.provider(url);
