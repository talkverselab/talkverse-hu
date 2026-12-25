import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:hungarian_universe/services/dialogue_service.dart';

/// 장면 설명 — 모든 화면 언어에서 번역되고, 학습자 자리 「A」 는 이름으로 나온다(12-26).
void main() {
  final all = [
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => RegExp(r'/R\d/.*\.json$').hasMatch(f.path)))
      Dialogue.fromJson(json.decode(f.readAsStringSync()) as Map<String, dynamic>),
  ];
  final a = RegExp(r'(?<!\p{L})[AА](?!\p{L})', unicode: true);
  for (final l in UiLang.langs.skip(1)) {
    test('장면 ${l.$1}', () {
      final s = <String, String>{};
      for (final f in Directory('data/i18n/content_tr/${l.$1}').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => a.path.compareTo(b.path))) {
        (json.decode(f.readAsStringSync()) as Map).forEach((k, v) => s['$k'] = '$v');
      }
      UiLang.setForTest(l.$1, s);
      expect(all.length, greaterThan(200));
      for (final d in all) {
        expect(RegExp('[가-힣]').hasMatch(d.sceneShown), isFalse, reason: '${d.id} ${d.sceneShown}');
        if (RegExp(r'(?<![A-Za-z])A ?(?=[가-힣])').hasMatch(d.scene)) expect(a.hasMatch(d.sceneShown), isFalse, reason: '${d.id} ${d.sceneShown}');
      }
      final en = all.firstWhere((d) => d.id.endsWith('r1_love_b4')).sceneShown;
      if (l.$1 == 'en') expect(en, startsWith('At a flea market. Alex holds'));
    });
  }
}
