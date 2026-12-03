import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import 'audio_service.dart';
import 'content_sync.dart';
import 'dialogue_service.dart';
import 'learner_prefs.dart';
import 'tts_service.dart';

/// 회화 턴·자주 쓰는 문장의 녹음 음성 — 베트남어앱 `dialogue_audio.dart` 를 옮김(2026-12-03).
/// 목록은 `ContentSync.audioIndex`(편 → 턴 → 판 m·f). 기기에 받은 파일이 있으면 파일, 없으면 주소로 재생.
/// 서버에 녹음을 올리면 앱이 목록을 받아 저절로 쓴다(새 빌드 없이). 녹음이 없는 줄은 지금까지처럼 기기 TTS([TtsService]).
class DialogueAudio {
  DialogueAudio._();
  static final DialogueAudio instance = DialogueAudio._();

  AudioPlayer? _player;
  Completer<void>? _wait;
  int _gen = 0;
  bool _stopped = false;

  /// 학습자 성별 판의 녹음 한 줄. 그 판이 없으면 있는 판(화자 성별이 원고에 정해진 편은 한 판만 올려도 된다). 없으면 null.
  static AudioLine? line(String? episode, int turn) {
    if (episode == null) return null;
    final v = ContentSync.instance.audioIndex[episode]?[turn];
    if (v == null || v.isEmpty) return null;
    return v[LearnerPrefs.isFemale ? 'f' : 'm'] ?? v[LearnerPrefs.isFemale ? 'm' : 'f'] ?? v.values.first;
  }

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '');

  /// 소리 내어 읽는 글 — 괄호 안 설명은 읽지 않는다. `{name}` 같은 빈칸은 그대로 둔다([sameText] 가 처리).
  static String spoken(String tl) => tl.replaceAll(RegExp(r'\([^)]*\)'), '').trim();

  /// 녹음 문장과 지금 대사가 같은지 — 대소문자·구두점·공백은 무시, 대사의 `{name}`(그 밖의 `{…}` 빈칸도) 자리는 녹음의 어떤 말과도 맞는다.
  static bool sameText(String rec, String script) {
    final parts = script.split(RegExp(r'\{[a-z_]+\}')).map(_norm).toList();
    final r = _norm(rec);
    if (parts.length == 1) return r == parts[0];
    if (!r.startsWith(parts.first) || !r.endsWith(parts.last)) return false;
    var at = parts.first.length;
    for (final p in parts.sublist(1, parts.length - 1)) {
      final i = r.indexOf(p, at);
      if (i < 0) return false;
      at = i + p.length;
    }
    return at <= r.length - parts.last.length;
  }

  /// 지금 대사와 맞는 녹음 한 줄 — 녹음이 없거나 대사가 바뀌어 옛 녹음과 다르면 null(기기 TTS 로 넘어감).
  static AudioLine? forTurn(Dialogue d, DialogueTurn t) {
    final a = line(d.id, t.num);
    final s = spoken(t.tl);
    return a != null && _norm(a.text).isNotEmpty && sameText(a.text, s) ? a : null;
  }

  /// 자주 쓰는 문장(서버 음성 목록의 편 id 가 `l0_` 로 시작) — 글자로 찾는다.
  static Object? _phraseSrc;
  static bool _phraseFemale = false;
  static Map<String, (String, int)> _phrase = const {};
  static (String, int)? phrase(String text) {
    final idx = ContentSync.instance.audioIndex;
    if (idx.isEmpty) return null;
    if (!identical(idx, _phraseSrc) || _phraseFemale != LearnerPrefs.isFemale) {
      _phraseSrc = idx;
      _phraseFemale = LearnerPrefs.isFemale;
      _phrase = {
        for (final e in idx.entries)
          if (e.key.startsWith('l0_'))
            for (final t in e.value.keys)
              if (line(e.key, t) case final l?) _norm(l.text): (e.key, t),
      }..remove('');
    }
    return _phrase[_norm(text)];
  }

  /// 녹음을 끝까지 재생한다. 녹음이 없거나 재생에 실패하면 false(부르는 쪽이 기기 TTS 로 넘긴다).
  /// 재생 도중·준비 도중에 [stop] 이나 다른 재생이 끼어들면 true(이미 넘어간 줄이니 TTS 로 다시 읽지 않는다).
  Future<bool> play(String? episode, int turn, {double rate = 1.0}) async {
    final l = line(episode, turn);
    if (l == null) return false;
    final my = ++_gen;
    _stopped = false;
    try {
      await TtsService.instance.stop();
      await AudioService.instance.ensureLoaded(); // iOS 재생 카테고리(무음 스위치에서도 소리)
      final p = _player ??= AudioPlayer();
      await p.stop();
      final old = _wait;
      if (old != null && !old.isCompleted) old.complete();
      final done = _wait = Completer<void>();
      final sub = p.onPlayerComplete.listen((_) {
        if (!done.isCompleted) done.complete();
      });
      try {
        final url = '${ContentSync.instance.base}/${l.key}';
        final f = ContentSync.instance.localFile(url);
        await p.setPlaybackRate(rate);
        await p.play(f != null ? DeviceFileSource(f.path) : UrlSource(url)).timeout(const Duration(seconds: 12));
        if (my != _gen) {
          if (_stopped) await p.stop(); // 준비하는 사이에 멈춤이 들어왔다
          return true;
        }
        await p.setPlaybackRate(rate); // 일부 기기는 재생을 시작한 뒤에야 속도가 먹는다
        await done.future.timeout(Duration(milliseconds: (l.ms / rate).round() + 6000), onTimeout: () {});
      } finally {
        await sub.cancel();
      }
      return true;
    } catch (e) {
      debugPrint('DialogueAudio: 재생 실패 $episode/$turn $e');
      return my != _gen;
    }
  }

  /// 대사 한 줄의 녹음을 끝까지 재생. 맞는 녹음이 없으면 false.
  Future<bool> playTurn(Dialogue d, DialogueTurn t, {double rate = 1.0}) async =>
      forTurn(d, t) != null && await play(d.id, t.num, rate: rate);

  /// 녹음과 기기 TTS 를 함께 멈춘다.
  Future<void> stop() async {
    _gen++;
    _stopped = true;
    final w = _wait;
    if (w != null && !w.isCompleted) w.complete();
    try {
      await _player?.stop();
    } catch (_) {}
    await TtsService.instance.stop();
  }
}

/// 자주 쓰는 문장 듣기 — 서버에 그 글의 녹음이 있으면 그것, 없으면 기기 TTS.
Future<void> speakPhrase(String text) async {
  final hit = DialogueAudio.phrase(text);
  if (hit != null && await DialogueAudio.instance.play(hit.$1, hit.$2)) return;
  await TtsService.instance.speak(text);
}
