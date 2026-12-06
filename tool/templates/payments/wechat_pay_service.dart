import 'dart:async';
import 'package:fluwx/fluwx.dart';

class WechatPayOrder {
  final String? appId, nonceStr, packageValue, partnerId, prepayId, sign, timeStamp;

  const WechatPayOrder({
    this.appId,
    this.nonceStr,
    this.packageValue,
    this.partnerId,
    this.prepayId,
    this.sign,
    this.timeStamp,
  });

  factory WechatPayOrder.fromJson(Map<String, dynamic> j) => WechatPayOrder(
    appId: j['appId']?.toString(),
    nonceStr: j['nonceStr']?.toString(),
    packageValue: j['packageValue']?.toString(),
    partnerId: j['partnerId']?.toString(),
    prepayId: j['prepayId']?.toString(),
    sign: (j['sign'] ?? j['sing'])?.toString(),
    timeStamp: j['timeStamp']?.toString(),
  );
}

class WechatPayService {
  WechatPayService._();

  static Fluwx? _fluwx;
  static String? _appId;
  static FluwxCancelable? _sub;
  static final _ctrl = StreamController<WeChatResponse>.broadcast();

  static Stream<WeChatResponse> get purchaseStream => _ctrl.stream;

  static Future<void> init({required String appId, String? universalLink}) async {
    final sdk = _fluwx ??= Fluwx();
    if (_appId != appId && appId.isNotEmpty) {
      await sdk.registerApi(appId: appId, universalLink: universalLink);
      _appId = appId;
    }
    _sub ??= sdk.addSubscriber((res) {
      if (!_ctrl.isClosed) _ctrl.add(res);
    });
  }

  static Future<void> purchase(WechatPayOrder order) async {
    final appId = (order.appId ?? _appId ?? '').trim();
    if (appId.isEmpty) throw ArgumentError('微信支付 appId 不能为空');
    await init(appId: appId);

    final ts = int.tryParse(order.timeStamp?.trim() ?? '');
    if (ts == null) throw FormatException('微信支付 timeStamp 非法: ${order.timeStamp}');

    final completer = Completer<void>();
    late final StreamSubscription<WeChatResponse> listener;
    listener = purchaseStream.listen((res) {
      if (res is! WeChatPaymentResponse || completer.isCompleted) return;
      if (res.errCode == 0) {
        completer.complete();
      } else if (res.errCode == -2) {
        completer.completeError('取消支付');
      } else {
        completer.completeError(res.errStr?.isNotEmpty == true ? res.errStr! : '支付失败');
      }
      listener.cancel();
    });

    final ok = await _fluwx!.pay(
      which: Payment(
        appId: appId,
        partnerId: order.partnerId ?? '',
        prepayId: order.prepayId ?? '',
        packageValue: order.packageValue ?? '',
        nonceStr: order.nonceStr ?? '',
        timestamp: ts,
        sign: order.sign ?? '',
      ),
    );
    if (!ok && !completer.isCompleted) {
      await listener.cancel();
      throw Exception('无法拉起微信支付，请检查微信是否已安装');
    }
    return completer.future;
  }

  static Future<void> dispose() async {
    _sub?.cancel();
    _sub = null;
    _fluwx = null;
    _appId = null;
    await _ctrl.close();
  }
}
