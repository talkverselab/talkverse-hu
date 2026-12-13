import 'package:flutter/material.dart' hide Text;

import '../core/l10n.dart';
import '../core/tr_text.dart';

/// 진행 중인 시험·퀴즈에서 뒤로 가기(제스처·뒤로 단추)를 누르면 한 번 묻는다(외부 리뷰 12-13 — 진행 중 화면에 PopScope).
class LeaveGuard extends StatelessWidget {
  final bool active;
  final Widget child;
  const LeaveGuard({super.key, required this.active, required this.child});

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
    canPop: !active,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(tr('그만둘까요?')),
          content: Text(tr('지금 풀던 문제는 저장되지 않아요.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('계속하기')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('그만두기')),
            ),
          ],
        ),
      );
      if (ok == true && context.mounted) Navigator.of(context).pop();
    },
    child: child,
  );
}
