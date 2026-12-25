import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/prefs.dart';

import '../core/platform.dart';
import 'account.dart';

/// 판매 상품 하나. 가격은 스토어에서 받은 값만 보인다(코드에 원화·할인을 박지 않음 — PAYWALL_SPEC 11-23).
/// 상품 ID 규칙 = Talkverse 공통(2026-11-09 사용자 최종 확정, ~/talkverse/PRICING.md 앱 정가/할인가): 언어 1개 `lang_<코드>_1m`·`_3m`·`_1y`(자동 갱신 구독)·`_life`(비소모성),
/// 종합 패키지(모든 언어) `all_1y`·`all_life`. 앱 안에서는 사이트 가격을 안내·유도하지 않는다(스토어 규정).
class Plan {
  final String id;
  final int months; // 0 = 평생
  final bool bundle;
  const Plan(this.id, this.months, {this.bundle = false});
  bool get lifetime => months == 0;
}

/// 앱 안 결제 — Talkverse 공용 클라이언트(한자앱 방식). 결제는 스토어(iOS StoreKit 2 · Android Play Billing),
/// 이용권 기록은 Talkverse ID(auth.talkverse.uk POST /me/purchases).
/// - 로그인 없이도 사고 복원할 수 있다(스토어가 기억 → 이 기기에 저장).
/// - 로그인돼 있으면 서버가 스토어에 확인해 계정 이용권으로 기록 → 다른 기기·다른 플랫폼에서도 열림. 로그인 전에 산 것은 로그인할 때 서버로 보낸다.
/// - 구독은 기기에 「구매 시각 + 기간 + 3일」까지만 열어 둔다. 자동 갱신되면 스토어가 새 거래를 보내 기한이 늘어난다(해지하면 그 기한에 닫힘).
///   기간의 최종 판단은 서버(계정 이용권)가 한다.
class Purchase {
  /// 통합 앱 연결(2026-11-09): false 면 이 패키지가 스토어 구매 스트림을 직접 듣지 않는다 —
  /// 통합 앱의 공용 결제가 스트림 하나를 듣고 [onPurchaseUpdates] 로 넘기며, completePurchase 도 통합 앱이 한다.
  static bool ownStream = true;

  Purchase._();

  static String lang = 'hu';
  static List<Plan> plans = const [];
  /// 상품 ID → 만료 시각(ms, 평생이면 0)
  static final owned = ValueNotifier<Map<String, int>>(const {});
  static final products = ValueNotifier<Map<String, ProductDetails>>(const {});
  /// 스토어에 상품을 물어보기를 마쳤나(성공·실패 모두). true 인데 [products] 가 비면 결제 화면은 「잠시 뒤 다시 시도」.
  static final queried = ValueNotifier<bool>(false);
  static const _kOwn = 'entitlement_v1'; // Prefs 가 언어 접두를 붙임 → hu_entitlement_v1
  static const _kAll = 'all_entitlement_v1'; // 종합 이용권 — 22개 언어 공통 키(접두 없음)
  static bool _silent = false; // 시작 때 조용한 복원 조회(화면 안내 없음)
  /// 구매 진행 상태 알림(화면이 듣고 안내): null = 없음, 'pending' · 'error' · 'done' · 'restored' · 'nothing'
  static final status = ValueNotifier<String?>(null);
  static StreamSubscription<List<PurchaseDetails>>? _sub;
  static bool _restoring = false, _restoredAny = false, _expiredAny = false;
  /// 옛 평생 상품 ID(2026-11-02 첫 판) — 복원·영수증에 오면 `lang_<코드>_life` 로 친다.
  static const _legacy = {'lang_hu': 'lang_hu_life', 'com.talkverse.hungarianUniverse.lifetime': 'lang_hu_life'};

  static Plan? plan(String id) => plans.where((p) => p.id == id).firstOrNull;

  /// 이 언어를 열 수 있는가 — 언어 상품(lang_<코드>_*) 또는 종합(all_*) 중 기한이 남은 것이 있으면.
  static bool owns(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) => (e.key.startsWith('lang_${code}_') || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  static Future<void> configure(String code, List<Plan> list) async {
    lang = code;
    plans = list;
    final p = await Prefs.getInstance();
    Map<String, int> read(String? raw) => raw == null ? {} : (jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()));
    final m = <String, int>{...read(p.getString('iap_owned2')), ...read(p.getString(_kOwn))};
    try {
      m.addAll(read((await SharedPreferences.getInstance()).getString(_kAll)));
    } catch (_) {}
    if ((p.getStringList('iap_owned') ?? const []).contains(code)) m['lang_${code}_life'] = 0; // 옛 저장 방식(평생 하나)
    owned.value = m;
    Account.user.addListener(_onAccount);
    if (!(isIOS || isAndroid)) {
      queried.value = true;
      return;
    }
    if (ownStream) _sub ??= InAppPurchase.instance.purchaseStream.listen(onPurchaseUpdates, onError: (_) => status.value = 'error');
    await loadProducts();
    // 시작 때 조용한 복원 조회는 안드로이드만(uk 11-23 — iOS 는 restorePurchases 가 Apple ID 암호 창을 띄울 수 있어 「구매 복원」 단추로만,
    // 미완료 거래는 purchaseStream 이 자동으로 받는다). 화면 안내는 하지 않는다.
    if (ownStream && isAndroid) {
      _silent = true;
      try {
        await InAppPurchase.instance.restorePurchases();
      } catch (_) {}
      Future.delayed(const Duration(seconds: 6), () => _silent = false);
    }
  }

  /// 스토어 상품을 (다시) 받는다. 끝나면 [queried] = true.
  static bool _loading = false;
  static Future<void> loadProducts() async {
    if (_loading) return; // 겹쳐 부르지 않는다
    _loading = true;
    queried.value = false;
    try {
      if (await InAppPurchase.instance.isAvailable().timeout(const Duration(seconds: 10))) {
        final r = await InAppPurchase.instance.queryProductDetails({for (final x in plans) x.id}).timeout(const Duration(seconds: 10));
        products.value = {for (final d in r.productDetails) d.id: d};
      }
    } catch (_) {}
    _loading = false;
    queried.value = true;
  }

  /// 이용권 창을 열 때 — 상품을 아직 못 받았으면 지금 받는다(스토어 확인 10초 제한, NOTICES 12-10 04:30).
  static void ensureProducts() {
    if (products.value.isEmpty && !_loading && (isIOS || isAndroid)) loadProducts();
  }

  /// 스토어 표시 가격(예 ₩3,900). 상품을 못 받았으면 null.
  static String? price(String id) => products.value[id]?.price;

  static Future<bool> buy(String id) async {
    final d = products.value[id];
    if (d == null) {
      status.value = 'error';
      return false;
    }
    status.value = 'pending';
    // 자동 갱신 구독도 이 호출로 산다(in_app_purchase 는 구독·비소모성을 같은 경로로 처리).
    try {
      // 안드로이드: 이 언어의 다른 기간 구독이 살아 있으면 그 구독을 「바꾸는」 것으로 산다 — 두 구독이 겹쳐 결제되지 않게.
      // 살아 있는지는 사기 직전에 Play 에 묻는다(Play 의 구매 시각은 자동 갱신돼도 그대로라 「구매 시각+기간」으로는 알 수 없음, 12-25).
      GooglePlayPurchaseDetails? old;
      if (isAndroid && isLangSub(id)) {
        final past = await InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>().queryPastPurchases().timeout(const Duration(seconds: 10));
        if (past.error != null) {
          status.value = 'error'; // 옛 구독이 있는지 모르는 채로 새 구독을 팔지 않는다
          return false;
        }
        old = subToReplace(id, past.pastPurchases);
      }
      final ok = await InAppPurchase.instance.buyNonConsumable(purchaseParam: old == null
          ? PurchaseParam(productDetails: d)
          : GooglePlayPurchaseParam(
              productDetails: d,
              changeSubscriptionParam: ChangeSubscriptionParam(oldPurchaseDetails: old, replacementMode: ReplacementMode.withTimeProration)));
      if (!ok) status.value = 'error';
      return ok;
    } catch (_) {
      status.value = 'error'; // 스토어 호출 예외 — 'pending' 에 멈추지 않게(외부 리뷰 12-13)
      return false;
    }
  }

  /// 이 언어의 기간 구독(lang_hu_1m·3m·1y …)인가 — 평생·종합(all_*)은 아님.
  static bool isLangSub(String id) => RegExp('^lang_${RegExp.escape(lang)}_\\d+[my]\$').hasMatch(id);

  /// 안드로이드에서 [id] 구독을 살 때 넘길 옛 구독 — Play 가 돌려준 지금 구매 중 이 언어의 다른 기간 구독(가장 최근 것).
  @visibleForTesting
  static GooglePlayPurchaseDetails? subToReplace(String id, List<GooglePlayPurchaseDetails> live) {
    if (!isLangSub(id)) return null;
    final subs = [
      for (final p in live)
        if (p.productID != id && isLangSub(p.productID) && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased) p,
    ]..sort((a, b) => b.billingClientPurchase.purchaseTime.compareTo(a.billingClientPurchase.purchaseTime));
    return subs.firstOrNull;
  }

  /// 구매 복원(스토어 심사 요구). 결과는 [status] 로: 'restored' 또는 'nothing'.
  static Future<void> restore() async {
    _restoring = true;
    _restoredAny = false;
    _expiredAny = false;
    status.value = 'pending';
    try {
      await InAppPurchase.instance.restorePurchases().timeout(const Duration(seconds: 30));
    } catch (_) {
      _restoring = false;
      status.value = _restoredAny ? 'restored' : 'error'; // 스토어 예외·시간 초과 — 'pending' 에 멈추지 않게
      return;
    }
    // 복원할 것이 없으면 스트림에 아무것도 안 오는 플랫폼이 있다 — 잠시 뒤 결과를 정한다
    Future.delayed(const Duration(seconds: 4), () {
      if (_restoring) {
        _restoring = false;
        status.value = _restoredAny ? 'restored' : _expiredAny ? 'expired' : 'nothing';
      }
    });
  }

  static String? _known(String productId) {
    final id = _legacy[productId] ?? productId;
    return plan(id) != null || id.startsWith('lang_') || id.startsWith('all_') ? id : null;
  }

  /// 구매 갱신 처리. 단독 앱은 스토어 스트림이 직접 부르고, 통합 앱은 공용 결제가 이 언어 상품(lang_hu_*·all_*)만 골라 부른다.
  static Future<void> onPurchaseUpdates(List<PurchaseDetails> list) async {
    for (final pd in list) {
      final id = _known(pd.productID);
      switch (pd.status) {
        case PurchaseStatus.pending:
          if (!_silent) status.value = 'pending';
        case PurchaseStatus.error:
          if (!_silent) status.value = 'error';
        case PurchaseStatus.canceled:
          if (!_silent) status.value = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (id != null) {
            final exp = await _grant(id, pd);
            final live = exp == 0 || exp > DateTime.now().millisecondsSinceEpoch;
            if (pd.status == PurchaseStatus.purchased) {
              status.value = 'done';
            } else if (live) {
              _restoredAny = true; // 기한이 남은 것만 「복원됨」으로 센다(외부 리뷰 12-13)
              if (!_silent) status.value = 'restored';
              if (_restoring) _restoring = false;
            } else {
              _expiredAny = true; // 끝난 구독 — 결과는 restore() 가 「이용 기간이 끝난 구독」으로 알림
            }
          }
      }
      if (ownStream && pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd);
    }
  }

  @visibleForTesting
  static int expiryOf(String id, PurchaseDetails pd) {
    final months = plan(id)?.months ?? (id.endsWith('_1m') ? 1 : id.endsWith('_3m') ? 3 : id.endsWith('_1y') ? 12 : 0);
    if (months == 0) return 0;
    final t = DateTime.fromMillisecondsSinceEpoch(int.tryParse(pd.transactionDate ?? '') ?? DateTime.now().millisecondsSinceEpoch);
    final byTxn = DateTime(t.year, t.month + months, t.day + 3, t.hour, t.minute).millisecondsSinceEpoch;
    // 안드로이드: Play 가 돌려준 구독 = 지금 살아 있는 구독(끝난 것은 안 돌려줌). 구매 시각은 갱신돼도 처음 산 때라 그것만 보면 갱신한 사람이 잠긴다 → 지금부터 3일은 연다(12-25).
    if (pd is GooglePlayPurchaseDetails) {
      final live = DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch;
      return live > byTxn ? live : byTxn;
    }
    return byTxn;
  }

  /// 이용권을 기록하고 그 기한(ms, 평생 0)을 돌려준다.
  static Future<int> _grant(String id, PurchaseDetails pd) async {
    final exp = expiryOf(id, pd);
    final cur = owned.value[id];
    final keep = cur != null && (cur == 0 || (exp != 0 && cur > exp)); // 더 긴 기한이 있으면 유지
    if (!keep) owned.value = {...owned.value, id: exp};
    final p = await Prefs.getInstance();
    await p.setString('iap_owned2', jsonEncode(owned.value));
    await p.setString(_kOwn, jsonEncode({for (final e in owned.value.entries) if (e.key.startsWith('lang_$lang')) e.key: e.value}));
    try {
      final all = {for (final e in owned.value.entries) if (e.key.startsWith('all_')) e.key: e.value};
      if (all.isNotEmpty) {
        // 모든 언어 앱이 같이 쓰는 칸 — 다른 언어에서 적어 둔 더 긴 기한을 지우지 않게 읽어서 합친다(외부 리뷰 12-13)
        final sp = await SharedPreferences.getInstance();
        final merged = <String, int>{};
        try {
          final old = sp.getString(_kAll);
          if (old != null) merged.addAll((jsonDecode(old) as Map).map((k, v) => MapEntry('$k', (v as num).toInt())));
        } catch (_) {}
        for (final e in all.entries) {
          final cur = merged[e.key];
          if (cur == null || (cur != 0 && (e.value == 0 || e.value > cur))) merged[e.key] = e.value;
        }
        await sp.setString(_kAll, jsonEncode(merged));
      }
    } catch (_) {}
    // 서버로 보낼 영수증 — 로그인 전이면 쌓아 두었다가 로그인 때 보낸다
    final rec = {
      'platform': isIOS ? 'ios' : 'android',
      'product_id': pd.productID,
      if (isIOS) 'transaction_id': pd.purchaseID,
      if (isAndroid) 'purchase_token': pd.verificationData.serverVerificationData,
    };
    await p.setStringList('iap_pending', {...?p.getStringList('iap_pending'), jsonEncode(rec)}.toList());
    await _flush();
    return exp;
  }

  static void _onAccount() {
    if (Account.signedIn) _flush();
  }

  /// 쌓인 영수증을 계정에 붙인다. 실패한 것은 남겨 두고 다음에 다시.
  static Future<void> _flush() async {
    final at = Account.signedIn ? await Account.accessToken() : null;
    if (at == null) return;
    final p = await Prefs.getInstance();
    final left = <String>[];
    var sent = false;
    for (final s in [...?p.getStringList('iap_pending')]) {
      try {
        final r = await http.post(Uri.parse('${Account.base}/me/purchases'),
            headers: {'Authorization': 'Bearer $at', 'Content-Type': 'application/json'},
            body: jsonEncode({...jsonDecode(s) as Map<String, dynamic>, 'client_id': Account.clientId})).timeout(const Duration(seconds: 15));
        if (r.statusCode == 200) {
          sent = true;
        } else if (r.statusCode != 400) {
          left.add(s); // 401·403·404·409·429·5xx = 일시 오류일 수 있음 → 다시
        } // 400(잘못된 영수증)만 버린다
      } catch (_) {
        left.add(s);
      }
    }
    await p.setStringList('iap_pending', left);
    if (sent) await Account.refresh(); // 이용권 다시 받기
  }
}
