import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:hungarian_universe/services/art_service.dart';

/// 그림이 없는 낱말에 순위가 같은 다른 낱말의 그림을 붙이지 않는다(uk 12-26).
void main() {
  test('낱말 그림은 낱말이 정확히 맞을 때만', () async {
    final art = ArtService.instance
      ..setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [
          {'word': 'pogácsa', 'rank': 34, 'key_512': 'p.webp'},
        ],
      }));
    expect(await art.urlFor('pogácsa'), 'https://x/art/p.webp');
    expect(await art.urlFor('-t'), isNull);
    expect(art.urlForSync('-t'), isNull);
  });
}
