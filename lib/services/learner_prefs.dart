import 'package:flutter/foundation.dart';
import '../core/prefs.dart';
import '../core/ui_lang.dart';

/// 학습자 프로필(「나」) — 2026-11-02 사용자 지시 "성별이 정해지면 나가 나오는 거니까".
/// 회화의 화자 A = 학습자. 성별 → A 의 목소리(나중엔 장면 그림의 A 도), 이름 → `{name}` 자리.
class LearnerPrefs {
  LearnerPrefs._();
  static const _kName = 'learner_name';
  static const _kGender = 'learner_gender'; // male | female

  static final ValueNotifier<String> name = ValueNotifier('');
  static final ValueNotifier<String> gender = ValueNotifier('male');

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    name.value = p.getString(_kName) ?? '';
    gender.value = p.getString(_kGender) ?? 'male';
  }

  static Future<void> setName(String v) async {
    name.value = v.trim();
    (await Prefs.getInstance()).setString(_kName, name.value);
  }

  static Future<void> setGender(String v) async {
    gender.value = v == 'female' ? 'female' : 'male';
    (await Prefs.getInstance()).setString(_kGender, gender.value);
  }

  static bool get isFemale => gender.value == 'female';

  /// 화자 코드 → 목소리 성별. A = 학습자(프로필), C = 남성 조연, 그 밖(B·D) = 여성.
  static String voiceGender(String speaker) => speaker == 'A' ? gender.value : (speaker == 'C' ? 'male' : 'female');

  static final _hangul = RegExp('[가-힣]');

  /// 이름을 안 넣은 학습자의 기본 이름 — 빈칸 기호(○○) 대신 보인다(uk 화면 리뷰 12-09).
  static String defaultName({bool hangul = false}) => hangul ? (isFemale ? '스텔라' : '알렉스') : (isFemale ? 'Stella' : 'Alex');

  /// 나라 빈칸의 기본값 「한국」을 화면 언어로.
  static const _korea = {
    'ko': '한국', 'en': 'Korea', 'ja': '韓国', 'zh-Hant': '韓國', 'th': 'เกาหลี', 'id': 'Korea', 'ms': 'Korea', 'fil': 'Korea',
    'my': 'ကိုရီးယား', 'km': 'កូរ៉េ', 'lo': 'ເກົາຫຼີ', 'hi': 'कोरिया', 'uz': 'Koreya', 'kk': 'Корея', 'mn': 'Солонгос', 'es': 'Corea',
    'pt': 'Coreia', 'de': 'Korea', 'fr': 'Corée', 'it': 'Corea', 'nl': 'Korea', 'vi': 'Hàn Quốc',
    'zh-Hans': '韩国', 'ru': 'Корея', 'tr': 'Kore', 'pl': 'Korea', 'el': 'Κορέα', 'ar': 'كوريا', 'fa': 'کره', // 12-13 추가 7개
  };

  /// 본문의 `{name}`·`{country}` 치환. 이름이 없으면 기본 이름, 나라는 「한국」.
  /// [ko] = 뜻·독음 줄(한글이 남아 있으면 한글 이름, 번역된 줄이면 로마자). 헝가리어 줄은 로마자·헝가리어 표기.
  static String fill(String text, {bool ko = false}) {
    if (!text.contains('{')) return text;
    final hangul = ko && _hangul.hasMatch(text);
    final n = name.value.isNotEmpty ? name.value : defaultName(hangul: hangul);
    var out = text.replaceAll('{name}', n);
    if (ko) {
      out = out.replaceAll('{country}볼', '코레아볼'); // 독음 줄
      out = out.replaceAll('{country}', hangul ? '한국' : (_korea[UiLang.code] ?? 'Korea'));
      out = out.replaceAll('{city}', hangul ? '서울' : 'Seoul').replaceAll('{lang}', hangul ? '한국어' : 'Korean');
    } else {
      out = out.replaceAll('{country}ból', 'Koreából'); // 접미사 앞에서 a → á
      out = out.replaceAll('{country}', 'Korea').replaceAll('{city}', 'Szöul').replaceAll('{lang}', 'koreai');
    }
    return out;
  }
}
