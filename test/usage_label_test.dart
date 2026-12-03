import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/core/cliff.dart';
import 'package:hungarian_universe/services/usage.dart';

/// 화면 이름(12-01)과 열람 기록 문구·화면 목록(USAGE_LOG.md).
void main() {
  test('절벽 구간 이름 L0·L1·L2·L3(앞 두 구간은 L0 하나), 그 밖의 값은 그대로', () {
    expect(['R1', 'R2', 'R3', 'R4', 'R5', 'C', 'EXT'].map(cliffLabel), ['L0', 'L0', 'L1', 'L2', 'L3', 'C', 'EXT']);
    expect(['R1', 'R4', 'R5'].map(levelLabel), ['L1', 'L4', 'R5']);
    expect(['L1', 'L10', 'x'].map(senseLabel), ['S1', 'S10', 'x']);
  });

  test('결제 화면 한 줄·환불 기준 문구', () {
    expect(Usage.storeRefundLine, '환불 심사 때 이용 기록이 스토어에 제공될 수 있습니다.');
    expect(Usage.refundLine(30), contains('30%'));
    expect(Usage.lang, 'hu');
  });

  test('화면 목록: 회화 200편(옛 150 + 새 50) · 언어감각 S5 까지 무료, S6 부터 유료', () {
    final pages = {for (final p in (json.decode(File('tool/usage_catalog.json').readAsStringSync()) as Map)['pages'] as List) p['page']: p['tier']};
    expect(pages.keys.where((k) => !'$k'.contains('/')).length, 200);
    expect(pages['sense/L5-1'], 'free');
    expect(pages['sense/L6-1'], 'pro');
    // 회화 무료 = 편 파일의 free(12-03): L1 절반(37) · L2·L3 다섯 편씩
    int free(String pre) => pages.entries.where((e) => '${e.key}'.startsWith(pre) && e.value == 'free').length;
    expect(free('r1_'), 37);
    expect(free('l1_'), 10); // 새 1단계 문자 대화 20편 중 10편
    expect(free('l2_'), 0);
    expect(free('r2_'), 5);
    expect(free('r3_'), 5);
    expect(pages['r1_love_a1'], 'free');
    expect(pages['r1_love_c1'], 'pro');
  });
}
