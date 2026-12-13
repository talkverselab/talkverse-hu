import 'ui_lang.dart';

export 'ui_lang.dart';

/// UI 문구 — 고른 화면 언어의 번역 묶음(`i18n/<코드>.json`, 서버 원고)에서 찾고, 없으면 한국어 그대로.
/// 화면 언어는 29개(UiLang.langs, 12-13 7개 더함) — 옛 4개 언어 사전(l10n_dict.dart)은 번역 원고 `data/i18n/tr/` 로 옮겼다(2026-12-03).
String tr(String ko) => UiLang.tr(ko);

/// 보간 문구 — 템플릿의 `{0}`, `{1}`… 자리에 값을 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = UiLang.template(template) ?? template;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  // 영어 화면의 단수 — 「1 episodes」→「1 episode」(uk 12-10 영어 화면 확인)
  if (UiLang.code == 'en') s = s.replaceAllMapped(_oneMany, (m) => '${m[1]}${m[2]}');
  return s;
}

final _oneMany = RegExp(r'(?<![\d.,])(1 )(episode|turn|item|word|sentence|day|point|card|pattern|example|lesson|level|stage|letter)s\b');
