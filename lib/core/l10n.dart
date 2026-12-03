import 'ui_lang.dart';

export 'ui_lang.dart';

/// UI 문구 — 고른 화면 언어의 번역 묶음(`i18n/<코드>.json`, 서버 원고)에서 찾고, 없으면 한국어 그대로.
/// 화면 언어는 22개(UiLang.langs) — 옛 4개 언어 사전(l10n_dict.dart)은 번역 원고 `data/i18n/tr/` 로 옮겼다(2026-12-03).
String tr(String ko) => UiLang.tr(ko);

/// 보간 문구 — 템플릿의 `{0}`, `{1}`… 자리에 값을 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = UiLang.template(template) ?? template;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}
