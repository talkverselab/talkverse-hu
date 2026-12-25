import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 켤 때 준비(낱말 채우기·서버 확인)를 기다리는 동안 바로 보이는 첫 화면(uk 12-25 20:45, 본보기 ja f8c86c8).
/// 화면 언어를 읽기 전에도 그리므로 글자는 배우는 말의 이름만 둔다. MaterialApp 없이도 그려진다.
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: AppColors.washi,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Magyar',
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.sumi, decoration: TextDecoration.none)),
              SizedBox(height: 24),
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.muted)),
            ]),
          ),
        ),
      );
}
