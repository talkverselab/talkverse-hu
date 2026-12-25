import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';

/// 토크버스 필수 회화(12-14): 편 파일의 `series` 만 보고 맨 위 줄로 모으고, 서버 원고에서 태그를 빼면 원래 주제로 돌아간다.
void main() {
  test('필수 5편: 태그가 있으면 필수 줄, 빼면 원래 주제', () {
    final files = [for (final f in Directory('assets/data/dialogues').listSync(recursive: true)) if (f is File && RegExp(r"/tv_\d\d\.json$").hasMatch(f.path)) f];
    expect(files.length, 10);
    for (final f in files) {
      final m = json.decode(f.readAsStringSync()) as Map<String, dynamic>;
      final d = Dialogue.fromJson(m);
      expect(d.essential, isTrue);
      expect(d.topic, DialogueService.essential);
      expect(d.free, isTrue);
      expect(d.turns.length, inInclusiveRange(12, 18));
      final off = Dialogue.fromJson({...m}..remove('series'));
      expect(off.essential, isFalse);
      expect(off.topic, m['island']);
    }
    expect(DialogueService.topics.first, DialogueService.essential); // 레벨 안 맨 위 줄
  });
}
