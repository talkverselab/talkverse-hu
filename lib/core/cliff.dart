/// 헝가리어 절벽 구간 — 경계는 코드 이 한 곳에만 둔다(단어 화면·앱 소개가 같이 씀, 2026-11-07).
/// 형태소 토큰 누적 55/60/70/80% 에 처음 닿는 순위 = R1~R4 의 끝(`docs/DIALOGUE.md`). 80% 밖은 R5.
/// R5 는 1,500위에서 끊는다 — 헝가리어 절벽 단어표가 1,500개다(사용자 지시 2026-11-02, 일본어앱은 2,000).
class Cliff {
  Cliff._();
  static const ends = [105, 146, 306, 813];
  static const cap = 1500;
  static const capPct = 85.0;
  static const unit = 20; // 단원 하나의 단어 수

  static String regionOf(int rank) {
    for (var i = 0; i < ends.length; i++) {
      if (rank <= ends[i]) return 'R${i + 1}';
    }
    return 'R5';
  }
}

/// 화면 이름: 절벽 구간 R1~R5 → L0·L0·L1·L2·L3 — 앞 두 구간(옛 L0A·L0B)은 L0 하나로 보인다(사용자 2026-12-03 「L0A L0B -> L0로 통합」).
/// 내부 키·단어장 lv·편 id·경로·학습 기록은 R1~R5 그대로(기록을 잃지 않게). 그 밖의 값(C·EXT)은 그대로 돌려준다.
const kCliffNames = ['L0', 'L0', 'L1', 'L2', 'L3'];
String cliffLabel(String region) {
  final m = RegExp(r'^R([1-5])$').firstMatch(region);
  return m == null ? region : kCliffNames[int.parse(m.group(1)!) - 1];
}

/// 회화 단계 키 R1~R4 → 화면 L1~L4(번호 그대로, 네 단계까지).
String levelLabel(String key) {
  final m = RegExp(r'^R([1-4])$').firstMatch(key);
  return m == null ? key : 'L${m.group(1)}';
}

/// 언어감각 급 id L1~L10 → 화면 S1~S10(S = 세션). 내부 id·열람 기록 id 는 `L<n>` 그대로.
String senseLabel(String id) {
  final m = RegExp(r'^L(\d+)$').firstMatch(id);
  return m == null ? id : 'S${m.group(1)}';
}
