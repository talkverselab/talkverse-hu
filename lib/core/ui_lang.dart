import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/script_sync.dart';
import 'embed_env.dart';

/// 화면 언어(설명 언어) — 출시 43개국에서 쓰는 말 가운데 고른다(사용자 지시 2026-12-03, vi d0b2495 를 옮김).
/// 헝가리어는 가르치는 말이라 목록에 없고(원래 없음) 베트남어를 더해 22개.
/// + 사용자 12-13 추가 7개(간체 중국어·러시아어·튀르키예어·폴란드어·그리스어·아랍어·페르시아어, 한국어앱 목록에서 헝가리어만 뺌) = 29개.
/// 아랍어·페르시아어는 화면 전체를 오른쪽에서 왼쪽으로([rtl]).
/// 처음 로그인할 때 고르고 프로필에서 바꾼다. 원문은 한국어이고, 번역 묶음 `i18n/<코드>.json` 이
/// 「한국어 문장 → 그 언어 문장」 표다. 묶음은 서버 원고(ScriptSync)로도 받아 빌드 없이 고칠 수 있다.
/// 묶음에 없는 문장은 한국어 그대로 나온다.
class UiLang {
  UiLang._();

  /// (코드, 그 언어로 쓴 이름, 한국어 이름)
  static const langs = <(String, String, String)>[
    ('ko', '한국어', '한국어'),
    ('en', 'English', '영어'),
    ('ja', '日本語', '일본어'),
    ('zh-Hant', '繁體中文', '중국어 번체'),
    ('th', 'ไทย', '태국어'),
    ('id', 'Bahasa Indonesia', '인도네시아어'),
    ('ms', 'Bahasa Melayu', '말레이어'),
    ('fil', 'Filipino', '필리핀어'),
    ('my', 'မြန်မာ', '미얀마어'),
    ('km', 'ខ្មែរ', '크메르어'),
    ('lo', 'ລາວ', '라오어'),
    ('hi', 'हिन्दी', '힌디어'),
    ('uz', 'Oʻzbekcha', '우즈베크어'),
    ('kk', 'Қазақша', '카자흐어'),
    ('mn', 'Монгол', '몽골어'),
    ('es', 'Español', '스페인어'),
    ('pt', 'Português', '포르투갈어'),
    ('de', 'Deutsch', '독일어'),
    ('fr', 'Français', '프랑스어'),
    ('it', 'Italiano', '이탈리아어'),
    ('nl', 'Nederlands', '네덜란드어'),
    ('vi', 'Tiếng Việt', '베트남어'),
    ('zh-Hans', '简体中文', '중국어 간체'),
    ('ru', 'Русский', '러시아어'),
    ('tr', 'Türkçe', '튀르키예어'),
    ('pl', 'Polski', '폴란드어'),
    ('el', 'Ελληνικά', '그리스어'),
    ('ar', 'العربية', '아랍어'),
    ('fa', 'فارسی', '페르시아어'),
  ];

  /// 오른쪽에서 왼쪽으로 쓰는 말(아랍어·페르시아어) — 앱 틀(embed.dart MaterialApp.builder)이 화면 전체를 RTL 로 그린다(12-13).
  static bool isRtl(String c) => c == 'ar' || c == 'fa';
  static bool get rtl => isRtl(code);

  static String code = 'ko';
  static bool chosen = false;

  /// 바뀌면 앱 전체를 다시 그린다(main.dart 가 듣는다).
  static final ValueNotifier<String> notifier = ValueNotifier<String>('ko');

  /// 뜻풀이 묶음을 새로 받아 실었을 때 올라간다 — 이미 떠 있는 화면(홈 카드)이 듣고 다시 그린다.
  static final ValueNotifier<int> contentRev = ValueNotifier<int>(0);

  static const _key = '${storePrefix}ui_lang';
  static const _oldKey = '${storePrefix}app_lang'; // 옛 4개 언어 설정(ko·en·ja·zh) — 처음 한 번 옮긴다
  static Map<String, String> _s = const {};
  static List<(RegExp, String)> _t = const [];
  static Map<String, String> _c = const {}; // 화면 문구와 한국어가 겹치는 낱말 뜻(「나」= Me / I)
  static final Map<String, String> _memo = {};
  static final _hangul = RegExp('[가-힣]');
  static final _leadSpace = RegExp(r'^\S+\s+');
  static final _lead = RegExp(r'^([^\p{L}\p{N}]+)(\p{L}[\s\S]*)$', unicode: true);

  static String nameOf(String c) => langs.firstWhere((l) => l.$1 == c, orElse: () => langs.first).$2;

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    var c = p.getString(_key);
    if (c == 'zh') c = 'zh-Hans'; // 옛 「中文」(간체) 값 → 간체(12-13 간체가 생김)
    if (c == null) {
      // 옛 4개 언어 설정의 中文 은 간체 사전이었으므로 간체(zh-Hans)로 이어 간다(12-13)
      final old = p.getString(_oldKey);
      if (old != null && old != 'ko') {
        c = old == 'zh' ? 'zh-Hans' : old;
        await p.setString(_key, c);
      }
    }
    chosen = c != null;
    if (c != null && langs.any((l) => l.$1 == c)) {
      code = c;
      await _load();
    }
    notifier.value = code;
  }

  /// 기기 언어에서 짐작한 첫 제안.
  static String guess() {
    final l = PlatformDispatcher.instance.locale;
    // 중국어: 간체(글자 표시 Hans, 또는 표시가 없고 본토·싱가포르·말레이시아) / 그 밖은 번체(대만·홍콩·마카오)
    if (l.languageCode == 'zh') {
      return (l.scriptCode == 'Hans' || (l.scriptCode == null && const {'CN', 'SG', 'MY'}.contains(l.countryCode))) ? 'zh-Hans' : 'zh-Hant';
    }
    if (l.languageCode == 'tl') return 'fil';
    return langs.any((x) => x.$1 == l.languageCode) ? l.languageCode : 'en';
  }

  static Future<void> set(String c) async {
    code = c;
    chosen = true;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, c);
    await _load();
    notifier.value = c;
  }

  static Future<void> _load() => _load0();

  static Future<void> _load0({bool fetch = true}) async {
    _memo.clear();
    _s = const {};
    _t = const [];
    _c = const {};
    if (code == 'ko') return;
    final c = <String, String>{};
    final s = <String, String>{};
    final t = <(RegExp, String)>[];
    // 화면 문구 묶음(앱 안 + 서버 원고) → 학습 자료 뜻풀이 묶음(기기에 받아 둔 것, 고른 언어 것만)
    final texts = <String>[];
    // 고른 언어의 뜻풀이가 아직 없으면 영어 뜻풀이라도 — 그 위에 고른 언어 것을 얹는다(vi 5286523)
    for (final c in {'en', code}) {
      try {
        final f = await _contentFile(c);
        if (f.existsSync()) texts.add(await f.readAsString());
      } catch (_) {}
    }
    // 화면 문구 묶음은 맨 마지막 — 같은 말(학교·공원 등 지도 이름표)이 뜻풀이와 겹치면 화면 문구가 이긴다(12-13, es 3c0ef01)
    try {
      texts.add(await ScriptSync.instance.load('i18n/$code.json'));
    } catch (_) {}
    for (final text in texts) {
      try {
        final j = json.decode(text) as Map<String, dynamic>;
        (j['s'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
          if (v is String && v.isNotEmpty) s[k] = v;
        });
        (j['c'] as Map<String, dynamic>? ?? const {}).forEach((k, v) {
          if (v is String && v.isNotEmpty) c[k] = v;
        });
        for (final e in (j['t'] as List? ?? const [])) {
          final ko = e[0] as String, tr = e[1] as String;
          if (tr.isEmpty) continue;
          // 「{0}편 남음」 → ^(.+?)편 남음$
          final parts = ko.split(RegExp(r'\{\d+\}'));
          final order = RegExp(r'\{(\d+)\}').allMatches(ko).map((m) => m[1]!).toList();
          final re = RegExp('^${parts.map(RegExp.escape).join('(.+?)')}\$', dotAll: true);
          var out = tr;
          for (var i = 0; i < order.length; i++) {
            out = out.replaceAll('{${order[i]}}', '\u0001$i\u0002');
          }
          t.add((re, out));
        }
      } catch (_) {/* 묶음이 없으면 한국어 그대로 */}
    }
    _s = s;
    _t = t;
    _c = c;
    if (fetch) {
      if (code != 'en') _fetchContent('en').ignore();
      _fetchContent(code).ignore();
    }
  }

  /// 학습 자료 뜻풀이 묶음 — 언어마다 크므로(수만 문장) 고른 언어 것만, 서버 자리
  /// `script/<앱>/i18n_content/<코드>.json` 에서 받는다. 서버 파일이 바뀌면(ETag) 다시 받아 다음 화면부터 쓴다.
  static Future<File> _contentFile(String c) async =>
      File('${(await getApplicationSupportDirectory()).path}/${'${storePrefix}i18n_content'}_$c.json');

  static Future<void> _fetchContent(String c) async {
    try {
      final p = await SharedPreferences.getInstance();
      final tagKey = '${storePrefix}i18n_content_etag_$c';
      final f = await _contentFile(c);
      final r = await http.get(
        Uri.parse('https://auth.talkverse.uk/art/script/hu/i18n_content/$c.json'),
        headers: {if (f.existsSync() && p.getString(tagKey) != null) 'If-None-Match': p.getString(tagKey)!},
      ).timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) return;
      json.decode(utf8.decode(r.bodyBytes)); // 깨진 것은 쓰지 않는다
      await f.writeAsBytes(r.bodyBytes, flush: true);
      final tag = r.headers['etag'];
      if (tag != null) await p.setString(tagKey, tag);
      if (c == code) {
        await _load0(fetch: false);
        contentRev.value++;
      }
    } catch (_) {/* 없거나 끊기면 다음에 */}
  }

  /// 틀 문구(`{0}개` 처럼 자리표가 든 한국어 틀)의 번역 틀 — 없으면 null. `trf()` 가 쓴다.
  static String? template(String ko) => code == 'ko' ? null : _s[ko];

  @visibleForTesting
  static void setForTest(String c, Map<String, String> s) {
    code = c;
    chosen = true;
    _s = s;
    _t = const [];
    _memo.clear();
  }

  /// 낱말 뜻(학습 자료)을 고른 화면 언어로 — 같은 한국어가 화면 문구에도 있으면 학습 자료 쪽 번역을 쓴다.
  static String trWord(String ko) => code == 'ko' ? ko : (_c[ko] ?? tr(ko));

  /// 한국어 문장을 고른 화면 언어로. 표에 없으면 그대로.
  static String tr(String ko) {
    if (code == 'ko' || ko.isEmpty || !_hangul.hasMatch(ko)) return ko;
    final hit = _s[ko];
    if (hit != null) return hit;
    final m = _memo[ko];
    if (m != null) return m;
    var out = ko;
    final trimmed = ko.trim();
    final h2 = trimmed.length != ko.length ? _s[trimmed] : null;
    if (h2 != null) {
      out = ko.replaceFirst(trimmed, h2);
    } else {
      for (final (re, tpl) in _t) {
        final mm = re.firstMatch(ko);
        if (mm == null) continue;
        out = tpl.replaceAllMapped(RegExp('\u0001(\\d+)\u0002'), (x) => tr(mm.group(int.parse(x[1]!) + 1) ?? ''));
        break;
      }
      // 「💡 új = 새로운」「☕ 수업 끝나고」처럼 앞에 그림 글자·기호가 붙은 내용 — 앞을 떼고 뒤만 옮긴다
      if (identical(out, ko)) {
        final pm = _lead.firstMatch(trimmed);
        if (pm != null) {
          // 「💡 -ból/-ből = ~에서」처럼 내용이 기호로 시작하면 첫 빈칸 뒤에서 먼저 잘라 본다
          final sp = _leadSpace.firstMatch(pm[1]!);
          for (final cut in {if (sp != null) sp.end, pm[1]!.length}) {
            final rest = trimmed.substring(cut);
            final r = tr(rest);
            if (r != rest) {
              out = ko.replaceFirst(trimmed, '${trimmed.substring(0, cut)}$r');
              break;
            }
          }
        }
      }
    }
    if (_memo.length > 4000) _memo.clear();
    return _memo[ko] = out;
  }
}

/// 「A → B」 사이 화살표 — 오른쪽에서 왼쪽으로 쓰는 화면(아랍어·페르시아어)에서는 차례가 거꾸로 그려지므로 ←(12-13).
String get arrowFwd => UiLang.rtl ? '←' : '→';

extension UiLangString on String {
  /// 화면 언어로 옮긴 문장.
  String get tr => UiLang.tr(this);
}
