import 'package:flutter/material.dart' hide Text;
import '../core/cliff.dart';
import '../services/curriculum_service.dart';
import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/account.dart';
import '../data/entitlement.dart';
import '../data/purchase.dart';
import '../screens/login_screen.dart';

/// 프로필 · 설정 맨 위 '계정' 칸(한자 앱 me_screen 의 계정 칸을 옮김, 2026-11-02).
/// 로그인 전 = 로그인 타일 / 후 = 이름·이메일·로그아웃·계정 삭제(스토어 심사 요구). 아래에 평생 이용권·구매 복원.
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  // ListTile 물결이 보이게 Material 로 감싼다(배경색 있는 DecoratedBox 안이면 디버그 경고).
  static Widget _box({required Widget child}) => Material(
        color: AppColors.cal,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.gualda)),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: Account.user,
        builder: (context, u, _) => _box(
          child: u == null
              ? ListTile(
                  leading: const Icon(Icons.account_circle_outlined, color: AppColors.rojo),
                  title: Text(tr('로그인')),
                  subtitle: Text(tr('Talkverse 계정 하나로 모든 앱에서 (선택)'), style: const TextStyle(fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => LoginScreen.open(context),
                )
              : Column(children: [
                  ListTile(
                    leading: const Icon(Icons.account_circle, color: AppColors.rojo),
                    title: Text((u['display_name'] as String?) ?? tr('이름 없음')),
                    subtitle: u['email'] == null ? null : Text(u['email'] as String, style: const TextStyle(fontSize: 12)),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.tintaLight),
                    title: Text(tr('로그아웃')),
                    onTap: () => Account.signOut(),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_remove_outlined, color: AppColors.tintaLight),
                    title: Text(tr('계정 삭제')),
                    onTap: () => _confirmDelete(context),
                  ),
                ]),
        ),
      ),
      const SizedBox(height: 8),
      _box(
        child: Column(children: [
          ValueListenableBuilder<Map<String, int>>(
            valueListenable: Purchase.owned,
            builder: (context, _, _) => ListTile(
              leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.rojo),
              title: Text(tr('이용권')),
              subtitle: Text(Entitlement.premium ? tr('이용 중') : '${trf('잠긴 회화 전부 — {0} 나머지 편과 {1}–{2}', [levelLabel('R1'), levelLabel('R2'), levelLabel('R3')])} · ${tr('언어감각 익히기')} S${CurriculumService.instance.freeSenseLevels + 1}–S10', style: const TextStyle(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Entitlement.showPaywall(context),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.restore, color: AppColors.tintaLight),
            title: Text(tr('구매 복원')),
            subtitle: ValueListenableBuilder<String?>(
              valueListenable: Purchase.status,
              builder: (_, st, _) => Text(
                  switch (st) {
                    'pending' => tr('확인 중…'),
                    'restored' => tr('복원했습니다'),
                    'nothing' => tr('복원할 구매가 없습니다'),
                    _ => tr('이전에 산 이용권을 이 기기에서 다시 엽니다'),
                  },
                  style: const TextStyle(fontSize: 12)),
            ),
            onTap: () => Purchase.restore(),
          ),
        ]),
      ),
    ]);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('계정을 삭제할까요?')),
        content: Text('${tr('Talkverse 계정과 이름·이메일·로그인 정보가 지워지고 모든 기기에서 로그아웃됩니다. 이 기기의 학습 기록은 그대로 남습니다. 되돌릴 수 없습니다.')}\n\n${tr('구독은 계정을 지워도 해지되지 않습니다. App Store 나 Google Play 에서 따로 해지해 주세요.')}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('취소'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('삭제'), style: const TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Account.deleteAccount();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('삭제하지 못했습니다. 네트워크를 확인하고 다시 시도해 주세요.'))));
      }
    }
  }
}
