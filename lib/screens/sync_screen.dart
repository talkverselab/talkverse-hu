import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/spanish_decor.dart';

/// 그림(장면 컷·단어 그림) 내려받기 화면 — 먼저 개수·크기를 보이고 「지금 받기 / 나중에」를 묻는다(uk 12-25, de 와 같게).
/// 누르기 전에는 받지 않고, 「나중에」·「그만 받고 앱 열기」는 정말 멈춘다. 남은 그림은 프로필 · 설정에서 이어 받는다.
/// [next] 가 있으면 시작 화면(끝나면 그리로 넘어감), 없으면 설정에서 연 화면(끝나면 닫힘).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 한 번 지나가면 앱이 다시 그려져도(화면 언어 바꿈) 내려받기 화면을 다시 띄우지 않는다(NOTICES 12-10 00:55).
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  late final (int, int) _size = _sync.estimate; // 받는 동안 줄어들지 않게 처음 값을 쓴다
  bool _left = false;
  bool _started = false;
  int _failed = 0;

  bool get _atStart => widget.next != null;

  void _start() {
    setState(() {
      _started = true;
      _failed = 0;
    });
    _sync.download().then((_) {
      if (!mounted || _left) return;
      final (n, _) = _sync.estimate;
      if (n > 0) {
        setState(() => _failed = n);
      } else {
        _go();
      }
    });
  }

  void _later() {
    _sync.later().ignore();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    if (!_atStart) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next!,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  /// 뒤로 가기로 나가도 멈춘다. 닫히는 움직임이 끝나는 dispose 까지 미루면 그새 다시 연 화면의 받기를 멈출 수 있어 나갈 때 바로 한다.
  void _stopOnLeave() {
    if (_started && !_left) _sync.cancel();
    _left = true;
  }

  @override
  void dispose() {
    _stopOnLeave(); // 통합 앱에서 언어를 바꿔 통째로 사라질 때
    super.dispose();
  }

  Widget _primary(String label) => FilledButton(
        onPressed: _start,
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
      );

  Widget _secondary(String label) => OutlinedButton(
        onPressed: _later,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, minimumSize: const Size.fromHeight(46), side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final (n, mb) = _size;
    const small = TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _stopOnLeave();
      },
      child: Scaffold(
      backgroundColor: AppColors.washi,
      appBar: _atStart ? null : AppBar(title: Text(tr('그림 내려받기'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: GradText(tr('헝가리어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                const SizedBox(height: 28),
                Text(_started ? tr('그림을 내려받는 중') : tr('그림 내려받기'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 8),
                Text(trf('그림 {0}장 · 약 {1}MB', [n, mb]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 14),
                if (!_started) ...[
                  Text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.'), textAlign: TextAlign.center, style: small),
                  if (_atStart) ...[
                    const SizedBox(height: 6),
                    Text(tr('와이파이에서 받기를 권해요. 「나중에」를 고르면 받지 않고 앱을 엽니다.'), textAlign: TextAlign.center, style: small),
                    const SizedBox(height: 6),
                    Text(tr('「프로필 · 설정」에서 언제든 받을 수 있어요.'), textAlign: TextAlign.center, style: small),
                  ],
                  const SizedBox(height: 22),
                  _primary(tr('지금 받기')),
                  const SizedBox(height: 10),
                  _secondary(tr('나중에')),
                ] else ...[
                  ValueListenableBuilder<SyncProgress>(
                    valueListenable: _sync.progress,
                    builder: (context, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
                      ),
                      const SizedBox(height: 10),
                      Text('${p.done} / ${p.total}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  if (_failed > 0) ...[
                    Text(trf('그림 {0}장을 받지 못했어요.', [_failed]), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.beni)),
                    const SizedBox(height: 10),
                    _primary(tr('다시 받기')),
                    const SizedBox(height: 8),
                  ],
                  _secondary(!_atStart ? tr('닫기') : _failed > 0 ? tr('앱 열기') : tr('그만 받고 앱 열기')),
                ],
              ]),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
