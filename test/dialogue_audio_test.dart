import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/services/content_sync.dart';
import 'package:hungarian_universe/services/dialogue_audio.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';

void main() {
  group('sameText', () {
    test('대소문자·구두점·공백은 무시한다', () {
      expect(DialogueAudio.sameText('Jó napot kívánok!', 'jó napot  kívánok'), isTrue);
      expect(DialogueAudio.sameText('Köszönöm, jól vagyok.', 'Köszönöm jól vagyok'), isTrue);
    });

    test('글자가 다르면 다르다(억양 부호 포함)', () {
      expect(DialogueAudio.sameText('Jó napot!', 'Jó estét!'), isFalse);
      expect(DialogueAudio.sameText('Kor', 'Kór'), isFalse);
      expect(DialogueAudio.sameText('Jó napot kívánok!', 'Jó napot!'), isFalse);
    });

    test('{name} 자리는 녹음의 어떤 이름과도 맞는다', () {
      expect(DialogueAudio.sameText('Szia, Anna! Hogy vagy?', 'Szia, {name}! Hogy vagy?'), isTrue);
      expect(DialogueAudio.sameText('Anna vagyok.', '{name} vagyok.'), isTrue);
      expect(DialogueAudio.sameText('A nevem Anna.', 'A nevem {name}.'), isTrue);
      expect(DialogueAudio.sameText('Szia, Anna! Hol vagy?', 'Szia, {name}! Hogy vagy?'), isFalse);
      expect(DialogueAudio.sameText('Helló, Anna! Hogy vagy?', 'Szia, {name}! Hogy vagy?'), isFalse);
    });

    test('빈칸이 여럿이면 차례대로 맞춘다', () {
      expect(DialogueAudio.sameText('Anna vagyok, Budapesten élek.', '{name} vagyok, {city} élek.'), isTrue);
      expect(DialogueAudio.sameText('Anna élek, Budapesten vagyok.', '{name} vagyok, {city} élek.'), isFalse);
    });

    test('괄호 안 설명은 읽는 글에서 뺀다', () {
      expect(DialogueAudio.spoken('Szia! (웃으며)'), 'Szia!');
    });
  });

  group('음성 목록', () {
    tearDown(() => ContentSync.instance.audioIndex = {});

    test('빈 목록·모양이 다른 줄은 색인에 들어가지 않는다', () {
      expect(ContentSync.parseAudio('{"lang":"hu","count":0,"items":[]}'), isEmpty);
      expect(ContentSync.parseAudio('{}'), isEmpty);
      final idx = ContentSync.parseAudio(
          '{"items":[{"episode":"r1_a","turn":1,"voice":"m","key":"audio/hu/r1_a/x.mp4?v=1","ms":900,"text":"Szia!"},{"episode":"r1_a","turn":"2","voice":"m","key":"k","text":"x"},{"episode":"r1_a","turn":3,"voice":"m","text":"x"},7]}');
      expect(idx.keys, ['r1_a']);
      expect(idx['r1_a']!.keys, [1]);
      expect(idx['r1_a']![1]!['m']!.ms, 900);
      expect(() => ContentSync.parseAudio('<html>'), throwsFormatException);
    });

    test('녹음이 없으면 줄도 문장도 찾지 못한다(기기 TTS 로 간다)', () {
      const t = DialogueTurn(num: 1, speaker: 'A', tl: 'Szia!', gloss: '', rd: '', ko: '', note: '', tags: []);
      final d = Dialogue.fromJson({'id': 'r1_a', 'turns': []});
      expect(DialogueAudio.forTurn(d, t), isNull);
      expect(DialogueAudio.phrase('Igen.'), isNull);
    });

    test('녹음 글이 지금 대사와 같을 때만 쓴다 · 자주 쓰는 문장은 글자로 찾는다', () {
      ContentSync.instance.audioIndex = ContentSync.parseAudio('{"items":['
          '{"episode":"r1_a","turn":1,"voice":"m","key":"audio/hu/r1_a/1.mp4?v=1","ms":900,"text":"Szia!"},'
          '{"episode":"r1_a","turn":2,"voice":"m","key":"audio/hu/r1_a/2.mp4?v=1","ms":900,"text":"Régi szöveg."},'
          '{"episode":"l0_1","turn":4,"voice":"m","key":"audio/hu/l0/4.mp4?v=1","ms":500,"text":"Jól van."}]}');
      final d = Dialogue.fromJson({'id': 'r1_a', 'turns': []});
      DialogueTurn turn(int n, String tl) => DialogueTurn(num: n, speaker: 'A', tl: tl, gloss: '', rd: '', ko: '', note: '', tags: const []);
      expect(DialogueAudio.forTurn(d, turn(1, 'Szia! (손을 흔들며)'))?.key, 'audio/hu/r1_a/1.mp4?v=1');
      expect(DialogueAudio.forTurn(d, turn(2, 'Új szöveg.')), isNull);
      expect(DialogueAudio.forTurn(d, turn(3, 'Szia!')), isNull);
      expect(DialogueAudio.phrase('jól van'), ('l0_1', 4));
      expect(DialogueAudio.phrase('Szia!'), isNull);
    });
  });
}
