import 'package:flutter/widgets.dart';

import '../services/dialogue_service.dart';
import '../services/script_sync.dart';

/// 열려 있는 목록 화면이 늦게 도착한 서버 원고를 바로 보이게 한다(uk 12-25 ⑤, 본보기 pt ca0512c·pl 152c166).
/// 원고·번역 묶음이 바뀌었을 때와 회화 목록을 다시 읽었을 때 [onScript] 를 부른다.
/// 학습 중인 화면(편·시험·카드)에는 쓰지 않는다 — 하던 것이 중간에 바뀌지 않게.
mixin ScriptReload<T extends StatefulWidget> on State<T> {
  static final Listenable _any = Listenable.merge([ScriptSync.arrived, DialogueService.instance.revision]);

  void onScript();

  void _arrived() {
    if (mounted) onScript();
  }

  @override
  void initState() {
    super.initState();
    _any.addListener(_arrived);
  }

  @override
  void dispose() {
    _any.removeListener(_arrived);
    super.dispose();
  }
}
