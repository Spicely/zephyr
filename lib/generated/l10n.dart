// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin
// Made by Localizely
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes

class S {
  S();

  static S? _current;

  static S get current {
    assert(
      _current != null,
      'No instance of S was loaded. Try to initialize the S delegate before accessing S.current.',
    );
    return _current!;
  }

  static const AppLocalizationDelegate delegate = AppLocalizationDelegate();

  static Future<S> load(Locale locale) {
    final name = (locale.countryCode?.isEmpty ?? false)
        ? locale.languageCode
        : locale.toString();
    final localeName = Intl.canonicalizedLocale(name);
    return initializeMessages(localeName).then((_) {
      Intl.defaultLocale = localeName;
      final instance = S();
      S._current = instance;

      return instance;
    });
  }

  static S of(BuildContext context) {
    final instance = S.maybeOf(context);
    assert(
      instance != null,
      'No instance of S present in the widget tree. Did you add S.delegate in localizationsDelegates?',
    );
    return instance!;
  }

  static S? maybeOf(BuildContext context) {
    return Localizations.of<S>(context, S);
  }

  /// `Upgrade`
  String get upgrade {
    return Intl.message('Upgrade', name: 'upgrade', desc: '', args: []);
  }

  /// `Cancel`
  String get cancel {
    return Intl.message('Cancel', name: 'cancel', desc: '', args: []);
  }

  /// `Confirm`
  String get confirm {
    return Intl.message('Confirm', name: 'confirm', desc: '', args: []);
  }

  /// `Retry`
  String get retry {
    return Intl.message('Retry', name: 'retry', desc: '', args: []);
  }

  /// `No Data`
  String get noData {
    return Intl.message('No Data', name: 'noData', desc: '', args: []);
  }

  /// `Insufficient points balance`
  String get insufficientPoints {
    return Intl.message(
      'Insufficient points balance',
      name: 'insufficientPoints',
      desc: '',
      args: [],
    );
  }

  /// `Press back again to exit`
  String get pressAgainToExit {
    return Intl.message(
      'Press back again to exit',
      name: 'pressAgainToExit',
      desc: '',
      args: [],
    );
  }

  /// `Get Code`
  String get getVerifyCode {
    return Intl.message('Get Code', name: 'getVerifyCode', desc: '', args: []);
  }

  /// `Resend`
  String get resendVerifyCode {
    return Intl.message('Resend', name: 'resendVerifyCode', desc: '', args: []);
  }

  /// `Resend in {seconds}s`
  String resendInSeconds(Object seconds) {
    return Intl.message(
      'Resend in ${seconds}s',
      name: 'resendInSeconds',
      desc: '',
      args: [seconds],
    );
  }

  /// `Open app settings?`
  String get openAppSettingsPrompt {
    return Intl.message(
      'Open app settings?',
      name: 'openAppSettingsPrompt',
      desc: '',
      args: [],
    );
  }

  /// `Location permission denied`
  String get locationPermFailed {
    return Intl.message(
      'Location permission denied',
      name: 'locationPermFailed',
      desc: '',
      args: [],
    );
  }

  /// `Camera permission denied`
  String get cameraPermFailed {
    return Intl.message(
      'Camera permission denied',
      name: 'cameraPermFailed',
      desc: '',
      args: [],
    );
  }

  /// `Microphone permission denied`
  String get micPermFailed {
    return Intl.message(
      'Microphone permission denied',
      name: 'micPermFailed',
      desc: '',
      args: [],
    );
  }

  /// `Storage Permission Notice`
  String get storagePermTitle {
    return Intl.message(
      'Storage Permission Notice',
      name: 'storagePermTitle',
      desc: '',
      args: [],
    );
  }

  /// `{appName} requests storage access to save images, videos, and downloaded files.`
  String storagePermDesc(Object appName) {
    return Intl.message(
      '$appName requests storage access to save images, videos, and downloaded files.',
      name: 'storagePermDesc',
      desc: '',
      args: [appName],
    );
  }

  /// `Storage permission denied`
  String get storagePermFailed {
    return Intl.message(
      'Storage permission denied',
      name: 'storagePermFailed',
      desc: '',
      args: [],
    );
  }

  /// `Install Packages Notice`
  String get installPermTitle {
    return Intl.message(
      'Install Packages Notice',
      name: 'installPermTitle',
      desc: '',
      args: [],
    );
  }

  /// `{appName} requests package installation permission so updates can be installed in-app.`
  String installPermDesc(Object appName) {
    return Intl.message(
      '$appName requests package installation permission so updates can be installed in-app.',
      name: 'installPermDesc',
      desc: '',
      args: [appName],
    );
  }

  /// `Install permission denied`
  String get installPermFailed {
    return Intl.message(
      'Install permission denied',
      name: 'installPermFailed',
      desc: '',
      args: [],
    );
  }

  /// `Welcome to {appName}`
  String welcomeApp(Object appName) {
    return Intl.message(
      'Welcome to $appName',
      name: 'welcomeApp',
      desc: '',
      args: [appName],
    );
  }

  /// `We value your privacy and explain below how we collect, use, store, and protect your personal information.`
  String get privacyIntro {
    return Intl.message(
      'We value your privacy and explain below how we collect, use, store, and protect your personal information.',
      name: 'privacyIntro',
      desc: '',
      args: [],
    );
  }

  /// `Privacy Policy`
  String get privacyPolicyLink {
    return Intl.message(
      'Privacy Policy',
      name: 'privacyPolicyLink',
      desc: '',
      args: [],
    );
  }

  /// `Privacy Policy`
  String get privacyPolicyTitle {
    return Intl.message(
      'Privacy Policy',
      name: 'privacyPolicyTitle',
      desc: '',
      args: [],
    );
  }

  /// `User Agreement`
  String get userAgreementLink {
    return Intl.message(
      'User Agreement',
      name: 'userAgreementLink',
      desc: '',
      args: [],
    );
  }

  /// `User Agreement`
  String get userAgreementTitle {
    return Intl.message(
      'User Agreement',
      name: 'userAgreementTitle',
      desc: '',
      args: [],
    );
  }

  /// `Please read and understand the following terms:\n1. Device, location, and log information may be collected to improve service quality.\n2. Analytics are used to provide personalized features.\n3. Reasonable security safeguards protect your data against unauthorized access.\n4. You may access, update, or delete your personal information at any time.\n5. We will notify you promptly when this policy is updated.`
  String get privacyClauses {
    return Intl.message(
      'Please read and understand the following terms:\n1. Device, location, and log information may be collected to improve service quality.\n2. Analytics are used to provide personalized features.\n3. Reasonable security safeguards protect your data against unauthorized access.\n4. You may access, update, or delete your personal information at any time.\n5. We will notify you promptly when this policy is updated.',
      name: 'privacyClauses',
      desc: '',
      args: [],
    );
  }

  /// `Disagree`
  String get disagree {
    return Intl.message('Disagree', name: 'disagree', desc: '', args: []);
  }

  /// `Agree`
  String get agree {
    return Intl.message('Agree', name: 'agree', desc: '', args: []);
  }

  /// `New Version Available`
  String get newVersionFound {
    return Intl.message(
      'New Version Available',
      name: 'newVersionFound',
      desc: '',
      args: [],
    );
  }

  /// `What's New:`
  String get updateContentLabel {
    return Intl.message(
      'What\'s New:',
      name: 'updateContentLabel',
      desc: '',
      args: [],
    );
  }

  /// `Update Now`
  String get upgradeNow {
    return Intl.message('Update Now', name: 'upgradeNow', desc: '', args: []);
  }

  /// `Not Now`
  String get cancelUpgrade {
    return Intl.message('Not Now', name: 'cancelUpgrade', desc: '', args: []);
  }

  /// `Downloading, please wait...`
  String get downloadingWait {
    return Intl.message(
      'Downloading, please wait...',
      name: 'downloadingWait',
      desc: '',
      args: [],
    );
  }

  /// `Home`
  String get tabHome {
    return Intl.message('Home', name: 'tabHome', desc: '', args: []);
  }

  /// `Templates`
  String get tabTemplates {
    return Intl.message('Templates', name: 'tabTemplates', desc: '', args: []);
  }

  /// `Works`
  String get tabWorks {
    return Intl.message('Works', name: 'tabWorks', desc: '', args: []);
  }

  /// `Profile`
  String get tabMine {
    return Intl.message('Profile', name: 'tabMine', desc: '', args: []);
  }
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
      Locale.fromSubtags(languageCode: 'en'),
      Locale.fromSubtags(languageCode: 'zh'),
    ];
  }

  @override
  bool isSupported(Locale locale) => _isSupported(locale);
  @override
  Future<S> load(Locale locale) => S.load(locale);
  @override
  bool shouldReload(AppLocalizationDelegate old) => false;

  bool _isSupported(Locale locale) {
    for (var supportedLocale in supportedLocales) {
      if (supportedLocale.languageCode == locale.languageCode) {
        return true;
      }
    }
    return false;
  }
}
