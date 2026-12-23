import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../core/config/app_config.dart';

/// 스토어 구독(RevenueCat). 상품은 현재 Offering 의 패키지 `plus`·`pro`·`creator` 를 쓴다.
class PurchaseService {
  const PurchaseService();

  /// 결제 키가 없거나 지원하지 않는 플랫폼이면 구독 버튼을 열지 않는다
  bool get available => AppConfig.revenueCatKey.isNotEmpty;

  Future<void> _connect(String userId) async {
    if (!await Purchases.isConfigured) {
      await Purchases.configure(PurchasesConfiguration(AppConfig.revenueCatKey)..appUserID = userId);
    } else if (await Purchases.appUserID != userId) {
      await Purchases.logIn(userId); // 계정을 바꾼 경우
    }
  }

  Future<Map<String, Package>> _packages() async {
    final packages = (await Purchases.getOfferings()).current?.availablePackages ?? const <Package>[];
    return {for (final p in packages) p.identifier: p};
  }

  /// 상품별 스토어 표시 가격
  Future<Map<String, String>> prices(String userId) async {
    await _connect(userId);
    return (await _packages()).map((id, p) => MapEntry(id, p.storeProduct.priceString));
  }

  /// 결제를 마치면 true, 사용자가 취소하면 false. [replacing] 은 바꿀 기존 단계.
  Future<bool> buy(String userId, String id, {String? replacing}) async {
    await _connect(userId);
    final package = (await _packages())[id];
    if (package == null) throw StateError('상품 없음: $id');
    StoreProductChangeInfo? change;
    // Google Play 는 바꿀 구독을 알려 주지 않으면 두 개가 함께 결제된다 (App Store 는 구독 그룹이 처리)
    if (replacing != null && defaultTargetPlatform == TargetPlatform.android) {
      final old = (await Purchases.getCustomerInfo()).entitlements.active[replacing];
      if (old != null && old.store == Store.playStore) change = StoreProductChangeInfo(old.productIdentifier);
    }
    try {
      await Purchases.purchase(PurchaseParams.package(package, productChangeInfo: change));
      return true;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) == PurchasesErrorCode.purchaseCancelledError) return false;
      rethrow;
    }
  }

  Future<void> restore(String userId) async {
    await _connect(userId);
    await Purchases.restorePurchases();
  }
}

final purchaseServiceProvider = Provider((ref) => const PurchaseService());

final storePricesProvider = FutureProvider.autoDispose.family<Map<String, String>, String>(
    (ref, userId) => ref.watch(purchaseServiceProvider).prices(userId));
