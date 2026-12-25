import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/ui_lang.dart';

/// 회화 메모는 화면에서 「💡 메모」「✎ 메모」로 붙여 나온다 — 모든 화면 언어에서 옮겨지는가(12-26).
void main() {
  final notes = <String>{};
  void walk(dynamic o) {
    if (o is Map) {
      if (o['note'] is String) notes.add(o['note'] as String);
      o.values.forEach(walk);
    } else if (o is List) {
      o.forEach(walk);
    }
  }

  for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
    final d = json.decode(f.readAsStringSync());
    walk(d is Map && d['turns'] is List ? d['turns'] : d);
  }
  notes.removeWhere((n) => !RegExp('[가-힣]').hasMatch(n));

  test('메모를 번역 앞에 기호와 붙여 쓰는 자리가 없다', () {
    final glued = RegExp(r"[^\s'{] ?\$\{\w+\.note!?\}|\$\{\w+\.note!?\}'");
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(glued.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  for (final l in UiLang.langs.skip(1)) {
    test('메모 ${l.$1}', () {
      final s = <String, String>{};
      for (final f in (Directory('data/i18n/content_tr/${l.$1}').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
        ..sort((a, b) => a.path.compareTo(b.path)))) {
        (json.decode(f.readAsStringSync()) as Map).forEach((k, v) => s['$k'] = '$v');
      }
      (json.decode(File('assets/data/i18n/${l.$1}.json').readAsStringSync())['s'] as Map).forEach((k, v) => s['$k'] = '$v');
      UiLang.setForTest(l.$1, s);
      final bad = [
        for (final n in notes)
          for (final mark in ['💡', '✎'])
            // 화면과 같은 꼴: 먼저 옮기고 기호를 붙인 글자를 Text 가 한 번 더 찾는다
            if (s[n] == null || UiLang.tr('$mark ${UiLang.tr(n)}') != '$mark ${s[n]}') '$mark $n → ${UiLang.tr('$mark ${UiLang.tr(n)}')}',
      ];
      expect(notes.length, greaterThan(1000));
      expect(bad, isEmpty);
    });
  }
}
