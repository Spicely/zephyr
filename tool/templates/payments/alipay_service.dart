import 'package:tobias/tobias.dart';

class AlipayService {
  AlipayService._();

  static final Tobias _tobias = Tobias();

  static Future<void> purchase(String order) async {
    if (order.trim().isEmpty) throw ArgumentError('支付宝订单签名字符串不能为空');
    final res = await _tobias.pay(order);
    final status = res['resultStatus']?.toString();
    if (status == '9000') return;
    if (status == '6001') throw Exception('取消支付');
    final memo = res['memo']?.toString();
    throw Exception((memo != null && memo.isNotEmpty) ? memo : '支付失败');
  }
}
