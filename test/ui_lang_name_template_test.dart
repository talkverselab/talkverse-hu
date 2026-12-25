import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/embed_env.dart';
import 'package:hungarian_universe/core/ui_lang.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 이름이 든 회화 문장(「{0}입니다.」 같은 틀)이 고른 화면 언어로 나오는가 — 영어 뜻풀이가 밑에 깔려도 영어로 새지 않는다(12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('ui_lang_name');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() => dir.deleteSync(recursive: true));

  Map<String, String> source(String code) => {
        for (final f in (Directory('data/i18n/content_tr/$code').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
          ..sort((a, b) => a.path.compareTo(b.path))))
          for (final e in (json.decode(f.readAsStringSync()) as Map<String, dynamic>).entries) e.key: '${e.value}',
      };

  test('모든 화면 언어에서 이름 틀이 고른 언어로 나온다', () async {
    final keys = [for (final e in json.decode(File('data/i18n/en_name_templates.json').readAsStringSync()) as List) '${e[0]}'];
    expect(keys.length, greaterThanOrEqualTo(19));
    final all = {for (final l in UiLang.langs.skip(1)) l.$1: source(l.$1)};
    File file(String c) => File('${dir.path}/${storePrefix}i18n_content_$c.json');
    void put(String c, bool withT) {
      final t = [
        if (withT)
          for (final k in keys) [k, all[c]![k.replaceAll('{0}', '{name}')]!.replaceAll('{name}', '{0}')]
      ];
      file(c).writeAsStringSync(json.encode({'s': {}, 't': t, 'c': {}}));
    }

    for (final enHasT in [false, true]) {
      // true = 영어 뜻풀이에 틀이 남아 있어도 고른 언어가 이긴다
      for (final c in all.keys) {
        put('en', enHasT);
        if (c != 'en') put(c, true);
        SharedPreferences.setMockInitialValues({'${storePrefix}ui_lang': c});
        await UiLang.init();
        for (final k in keys) {
          final want = all[c]![k.replaceAll('{0}', '{name}')]!;
          // {country} 는 화면이 먼저 채우는 자리라 그대로 둔다
          expect(UiLang.tr(k.replaceAll('{0}', 'Stella')), want.replaceAll('{name}', 'Stella'), reason: '$c $k');
        }
      }
    }
  });
}
