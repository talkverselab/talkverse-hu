import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hungarian_universe/core/embed_env.dart';
import 'package:hungarian_universe/core/ui_lang.dart';

/// 첫 실행 — 언어를 고르기 전에도 내려받기 화면이 기기 언어로 나오는가(12-25, 본보기 vi).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('ui_lang_first');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() => dir.deleteSync(recursive: true));

  test('첫 실행 — 고른 값이 없으면 기기 언어로 짐작하고 고르기 화면은 그대로 나온다', () async {
    SharedPreferences.setMockInitialValues({});
    await UiLang.init();
    expect(UiLang.guess(), 'en'); // 시험 기기 = en_US
    expect(UiLang.code, 'en');
    expect(UiLang.notifier.value, 'en');
    expect(UiLang.chosen, isFalse);
    for (final s in [
      '헝가리어유니버스',
      '그림 내려받기',
      '그림을 내려받는 중',
      '와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.',
      '「프로필 · 설정」에서 언제든 받을 수 있어요.',
      '지금 받기',
      '나중에',
      '그만 받고 앱 열기',
      '그림 {0}장을 받지 못했어요.',
      '다시 받기',
      '앱 열기',
      // 앞서 나간 빌드(64)가 쓰는 문구 — 서버 묶음에 남겨 둔다
      '그림 준비 중',
      '처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.',
      '나중에 — 앱 먼저 열기(뒤에서 계속 받음)',
      '언어를 골라 주세요',
    ]) {
      expect(UiLang.tr(s), isNot(matches(RegExp('[가-힣]'))), reason: s);
    }
    expect(UiLang.template('그림 {0}장 · 약 {1}MB') ?? '그림', isNot(matches(RegExp('[가-힣]'))));
  });

  test('고른 값이 있으면 기기 언어와 상관없이 그것을 쓴다', () async {
    SharedPreferences.setMockInitialValues({'${storePrefix}ui_lang': 'ko'});
    await UiLang.init();
    expect(UiLang.code, 'ko');
    expect(UiLang.chosen, isTrue);
  });

  test('기기 언어 짐작 — 한국어는 한국어, 없는 말은 영어', () {
    expect(UiLang.guess(const Locale('ko', 'KR')), 'ko');
    expect(UiLang.guess(const Locale('ja', 'JP')), 'ja');
    expect(UiLang.guess(const Locale('tl', 'PH')), 'fil');
    expect(UiLang.guess(const Locale('sv', 'SE')), 'en');
  });
}
