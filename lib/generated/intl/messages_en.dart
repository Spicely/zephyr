// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a en locale. All the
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
  String get localeName => 'en';

  static String m0(appName) =>
      "${appName} requests package installation permission so updates can be installed in-app.";

  static String m1(seconds) => "Resend in ${seconds}s";

  static String m2(appName) =>
      "${appName} requests storage access to save images, videos, and downloaded files.";

  static String m3(appName) => "Welcome to ${appName}";

  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
    "agree": MessageLookupByLibrary.simpleMessage("Agree"),
    "cameraPermFailed": MessageLookupByLibrary.simpleMessage(
      "Camera permission denied",
    ),
    "cancel": MessageLookupByLibrary.simpleMessage("Cancel"),
    "cancelUpgrade": MessageLookupByLibrary.simpleMessage("Not Now"),
    "confirm": MessageLookupByLibrary.simpleMessage("Confirm"),
    "disagree": MessageLookupByLibrary.simpleMessage("Disagree"),
    "downloadingWait": MessageLookupByLibrary.simpleMessage(
      "Downloading, please wait...",
    ),
    "getVerifyCode": MessageLookupByLibrary.simpleMessage("Get Code"),
    "installPermDesc": m0,
    "installPermFailed": MessageLookupByLibrary.simpleMessage(
      "Install permission denied",
    ),
    "installPermTitle": MessageLookupByLibrary.simpleMessage(
      "Install Packages Notice",
    ),
    "insufficientPoints": MessageLookupByLibrary.simpleMessage(
      "Insufficient points balance",
    ),
    "locationPermFailed": MessageLookupByLibrary.simpleMessage(
      "Location permission denied",
    ),
    "micPermFailed": MessageLookupByLibrary.simpleMessage(
      "Microphone permission denied",
    ),
    "newVersionFound": MessageLookupByLibrary.simpleMessage(
      "New Version Available",
    ),
    "noData": MessageLookupByLibrary.simpleMessage("No Data"),
    "openAppSettingsPrompt": MessageLookupByLibrary.simpleMessage(
      "Open app settings?",
    ),
    "pressAgainToExit": MessageLookupByLibrary.simpleMessage(
      "Press back again to exit",
    ),
    "privacyClauses": MessageLookupByLibrary.simpleMessage(
      "Please read and understand the following terms:\n1. Device, location, and log information may be collected to improve service quality.\n2. Analytics are used to provide personalized features.\n3. Reasonable security safeguards protect your data against unauthorized access.\n4. You may access, update, or delete your personal information at any time.\n5. We will notify you promptly when this policy is updated.",
    ),
    "privacyIntro": MessageLookupByLibrary.simpleMessage(
      "We value your privacy and explain below how we collect, use, store, and protect your personal information.",
    ),
    "privacyPolicyLink": MessageLookupByLibrary.simpleMessage("Privacy Policy"),
    "privacyPolicyTitle": MessageLookupByLibrary.simpleMessage(
      "Privacy Policy",
    ),
    "resendInSeconds": m1,
    "resendVerifyCode": MessageLookupByLibrary.simpleMessage("Resend"),
    "retry": MessageLookupByLibrary.simpleMessage("Retry"),
    "storagePermDesc": m2,
    "storagePermFailed": MessageLookupByLibrary.simpleMessage(
      "Storage permission denied",
    ),
    "storagePermTitle": MessageLookupByLibrary.simpleMessage(
      "Storage Permission Notice",
    ),
    "tabHome": MessageLookupByLibrary.simpleMessage("Home"),
    "tabMine": MessageLookupByLibrary.simpleMessage("Profile"),
    "tabTemplates": MessageLookupByLibrary.simpleMessage("Templates"),
    "tabWorks": MessageLookupByLibrary.simpleMessage("Works"),
    "updateContentLabel": MessageLookupByLibrary.simpleMessage("What\'s New:"),
    "upgrade": MessageLookupByLibrary.simpleMessage("Upgrade"),
    "upgradeNow": MessageLookupByLibrary.simpleMessage("Update Now"),
    "userAgreementLink": MessageLookupByLibrary.simpleMessage("User Agreement"),
    "userAgreementTitle": MessageLookupByLibrary.simpleMessage(
      "User Agreement",
    ),
    "welcomeApp": m3,
  };
}
