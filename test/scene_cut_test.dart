import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/services/art_service.dart';

/// 장면 그림은 대화를 컷 수로 고르게 나눠 보인다(2026-12-26).
void main() {
  List<int> cuts(int total, int n) => [for (var t = 1; t <= total; t++) ArtService.cutNo(t, total, n)];

  test('대사를 컷 수로 고르게 나눈다', () {
    expect(cuts(8, 4), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, 4), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, 4), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, 4), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
    expect(cuts(8, 2), [1, 1, 1, 1, 2, 2, 2, 2]);
    expect(cuts(5, 1), [1, 1, 1, 1, 1]);
  });

  test('컷 수는 가장 큰 번호로 세고, 빠진 컷은 가까운 컷을 보인다', () {
    expect(ArtService.pickCut({}, 1, 8), isNull);
    expect([for (var t = 1; t <= 8; t++) ArtService.pickCut({1: 'a', 2: 'b', 4: 'd'}, t, 8)], ['a', 'a', 'b', 'b', 'b', 'b', 'd', 'd']);
  });
}
