// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a zh locale. All the
// messages from the main program should be duplicated here with the same
// function name.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:unnecessary_brace_in_string_interps, unnecessary_new
// ignore_for_file:prefer_single_quotes,comment_references, directives_ordering
// ignore_for_file:annotate_overrides,prefer_generic_function_type_aliases
// ignore_for_file:unused_import, file_names, avoid_escaping_inner_quotes
// ignore_for_file:unnecessary_string_interpolations, unnecessary_string_escapes

import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';

final messages = new MessageLookup();

typedef String MessageIfAbsent(String messageStr, List<dynamic> args);

class MessageLookup extends MessageLookupByLibrary {
  String get localeName => 'zh';

  static String m0(appName) =>
      "${appName}正在向您获取“应用安装权限”，同意后，用于在应用内打开应用的安装页面，以便用户安装最新的应用。";

  static String m1(seconds) => "重新获取${seconds}s";

  static String m2(appName) =>
      "${appName}正在向您获取“存储权限”，同意后，用于为您提供图片保存/视频保存/文件下载功能";

  static String m3(appName) => "欢迎使用 ${appName}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "agree": MessageLookupByLibrary.simpleMessage("同意"),
    "cameraPermFailed": MessageLookupByLibrary.simpleMessage("相机权限获取失败"),
    "cancel": MessageLookupByLibrary.simpleMessage("取消"),
    "cancelUpgrade": MessageLookupByLibrary.simpleMessage("取消更新"),
    "confirm": MessageLookupByLibrary.simpleMessage("确认"),
    "disagree": MessageLookupByLibrary.simpleMessage("不同意"),
    "downloadingWait": MessageLookupByLibrary.simpleMessage("下载中，请稍后"),
    "getVerifyCode": MessageLookupByLibrary.simpleMessage("获取验证码"),
    "installPermDesc": m0,
    "installPermFailed": MessageLookupByLibrary.simpleMessage("安装权限获取失败"),
    "installPermTitle": MessageLookupByLibrary.simpleMessage("应用安装权限使用说明"),
    "insufficientPoints": MessageLookupByLibrary.simpleMessage("积分余额不足"),
    "locationPermFailed": MessageLookupByLibrary.simpleMessage("定位权限获取失败"),
    "micPermFailed": MessageLookupByLibrary.simpleMessage("麦克风权限获取失败"),
    "newVersionFound": MessageLookupByLibrary.simpleMessage("发现新版本"),
    "noData": MessageLookupByLibrary.simpleMessage("暂无数据"),
    "openAppSettingsPrompt": MessageLookupByLibrary.simpleMessage("是否打开应用设置"),
    "pressAgainToExit": MessageLookupByLibrary.simpleMessage("再按一次退出应用"),
    "privacyClauses": MessageLookupByLibrary.simpleMessage(
      "请仔细阅读并理解以下隐私政策：\n1. 我们会收集您的设备信息、位置信息、日志信息等，以便为您提供更好的服务和体验。\n2. 我们会使用您的个人信息进行数据分析，以便为您提供个性化的服务和推荐。\n3. 我们会采取合理的安全措施保护您的个人信息，防止未经授权的访问、使用、披露或破坏。\n4. 您有权访问、修改、删除您的个人信息，并有权要求我们停止收集、使用您的个人信息。\n5. 我们会根据法律法规的要求，及时更新隐私政策，并在必要时通知您。",
    ),
    "privacyIntro": MessageLookupByLibrary.simpleMessage(
      "我们非常重视您的隐私保护，特此向您说明我们如何收集、使用、存储和保护您的个人信息。",
    ),
    "privacyPolicyLink": MessageLookupByLibrary.simpleMessage("《隐私协议》"),
    "privacyPolicyTitle": MessageLookupByLibrary.simpleMessage("隐私协议"),
    "resendInSeconds": m1,
    "resendVerifyCode": MessageLookupByLibrary.simpleMessage("重新获取"),
    "retry": MessageLookupByLibrary.simpleMessage("重试"),
    "storagePermDesc": m2,
    "storagePermFailed": MessageLookupByLibrary.simpleMessage("存储权限获取失败"),
    "storagePermTitle": MessageLookupByLibrary.simpleMessage("相册权限使用说明"),
    "tabHome": MessageLookupByLibrary.simpleMessage("首页"),
    "tabMine": MessageLookupByLibrary.simpleMessage("我的"),
    "tabTemplates": MessageLookupByLibrary.simpleMessage("做同款"),
    "tabWorks": MessageLookupByLibrary.simpleMessage("作品"),
    "updateContentLabel": MessageLookupByLibrary.simpleMessage("更新内容："),
    "upgrade": MessageLookupByLibrary.simpleMessage("更新"),
    "upgradeNow": MessageLookupByLibrary.simpleMessage("立即更新"),
    "userAgreementLink": MessageLookupByLibrary.simpleMessage("《用户协议》"),
    "userAgreementTitle": MessageLookupByLibrary.simpleMessage("用户协议"),
    "welcomeApp": m3,
  };
}
