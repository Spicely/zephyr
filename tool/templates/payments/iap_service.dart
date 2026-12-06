import 'dart:async';
import 'package:in_app_purchase/in_app_purchase.dart';

class IapService {
  IapService._();

  static InAppPurchase? _iap;
  static StreamSubscription<List<PurchaseDetails>>? _iapSub;
  static final _ctrl = StreamController<PurchaseDetails>.broadcast();

  static Stream<PurchaseDetails> get purchaseStream => _ctrl.stream;

  static void _ensureInit() {
    if (_iap != null) return;
    final iap = _iap = InAppPurchase.instance;
    _iapSub = iap.purchaseStream.listen((list) async {
      for (final d in list) {
        if (!_ctrl.isClosed) _ctrl.add(d);
        if (d.pendingCompletePurchase) await iap.completePurchase(d);
      }
    });
  }

  static Future<PurchaseDetails> purchase(String productId, {bool consumable = true}) async {
    _ensureInit();
    final iap = _iap!;
    if (!await iap.isAvailable()) throw StateError('当前设备不支持应用商店内购');

    final res = await iap.queryProductDetails({productId});
    if (res.error != null) throw Exception('查询商品失败: ${res.error!.message}');
    if (res.productDetails.isEmpty) throw Exception('未找到商品配置: $productId');

    final completer = Completer<PurchaseDetails>();
    late final StreamSubscription<PurchaseDetails> sub;
    sub = purchaseStream.listen((d) {
      if ((d.productID != productId && d.productID.isNotEmpty) || completer.isCompleted) return;
      switch (d.status) {
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          completer.complete(d);
          sub.cancel();
        case PurchaseStatus.error:
          completer.completeError(d.error?.message ?? '支付失败');
          sub.cancel();
        case PurchaseStatus.canceled:
          completer.completeError('取消支付');
          sub.cancel();
        case PurchaseStatus.pending:
          break;
      }
    });

    final param = PurchaseParam(productDetails: res.productDetails.first);
    final ok = consumable ? await iap.buyConsumable(purchaseParam: param) : await iap.buyNonConsumable(purchaseParam: param);
    if (!ok && !completer.isCompleted) {
      await sub.cancel();
      throw Exception('无法拉起应用内购收银台');
    }
    return completer.future;
  }

  static Future<void> restorePurchases() async {
    _ensureInit();
    await _iap?.restorePurchases();
  }

  static Future<void> dispose() async {
    await _iapSub?.cancel();
    _iapSub = null;
    _iap = null;
    await _ctrl.close();
  }
}
