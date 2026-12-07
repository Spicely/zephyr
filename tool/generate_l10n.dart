// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

/// Generates `lib/generated/l10n.dart` and `lib/generated/intl/messages_*.dart`
/// from `lib/l10n/intl_*.arb` using Flutter 3.50 `package:material_ui/material_ui.dart`.
Future<void> main() async {
  final root = File.fromUri(Platform.script).parent.parent.absolute;
  final l10nDir = Directory('${root.path}/lib/l10n');
  if (!await l10nDir.exists()) {
    stderr.writeln('Missing directory: ${l10nDir.path}');
    exit(1);
  }

  final arbByLocale = <String, Map<String, dynamic>>{};
  await for (final entity in l10nDir.list()) {
    if (entity is! File || !entity.path.endsWith('.arb')) continue;
    final name = entity.uri.pathSegments.last;
    final match = RegExp(r'^intl_([a-zA-Z_]+)\.arb$').firstMatch(name);
    if (match == null) continue;
    final locale = match.group(1)!;
    arbByLocale[locale] = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
  }

  if (arbByLocale.isEmpty) {
    stderr.writeln('No intl_<locale>.arb files found in ${l10nDir.path}');
    exit(1);
  }

  final locales = arbByLocale.keys.toList()..sort();
  final baseLocale = locales.contains('en') ? 'en' : locales.first;
  final baseMap = arbByLocale[baseLocale]!;
  final keys = baseMap.keys.where((k) => !k.startsWith('@')).toList();

  final outDir = Directory('${root.path}/lib/generated');
  final intlDir = Directory('${outDir.path}/intl');
  await intlDir.create(recursive: true);

  for (final locale in locales) {
    final map = arbByLocale[locale]!;
    await File('${intlDir.path}/messages_$locale.dart').writeAsString(
      _buildLocaleMessagesFile(locale, keys, map, baseMap),
    );
  }

  await File('${intlDir.path}/messages_all.dart').writeAsString(_buildMessagesAllFile(locales));
  await File('${outDir.path}/l10n.dart').writeAsString(_buildL10nClassFile(locales, keys, baseMap));
  print('Generated l10n (${locales.join(', ')}) with ${keys.length} keys.');
}

final _placeholderReg = RegExp(r'\{([a-zA-Z_][a-zA-Z0-9_]*)\}');

List<String> _extractPlaceholders(String template) {
  final seen = <String>[];
  for (final m in _placeholderReg.allMatches(template)) {
    final p = m.group(1)!;
    if (!seen.contains(p)) seen.add(p);
  }
  return seen;
}

String _escapeDoubleQuoted(String raw, {bool interpolatePlaceholders = false}) {
  final escaped = raw
      .replaceAll(r'\', r'\\')
      .replaceAll('"', r'\"')
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');
  if (!interpolatePlaceholders) return escaped;
  return escaped.replaceAllMapped(_placeholderReg, (m) => '\${${m.group(1)!}}');
}

String _escapeSingleQuoted(String raw, {bool interpolatePlaceholders = false}) {
  final escaped = raw
      .replaceAll(r'\', r'\\')
      .replaceAll("'", r"\'")
      .replaceAll(r'$', r'\$')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r');
  if (!interpolatePlaceholders) return escaped;
  return escaped.replaceAllMapped(_placeholderReg, (m) => '\${${m.group(1)!}}');
}

String _escapeDocComment(String raw) => raw.replaceAll('\n', r'\n').replaceAll('`', "'");

String _buildLocaleMessagesFile(
  String locale,
  List<String> keys,
  Map<String, dynamic> localeMap,
  Map<String, dynamic> fallbackMap,
) {
  final sortedKeys = List<String>.from(keys)..sort();
  final helpers = <String>[];
  final entries = <String>[];
  var helperIdx = 0;

  for (final key in sortedKeys) {
    final baseVal = (fallbackMap[key] ?? '').toString();
    final val = (localeMap[key] ?? baseVal).toString();
    final params = _extractPlaceholders(baseVal);
    if (params.isEmpty) {
      entries.add('    "$key": MessageLookupByLibrary.simpleMessage("${_escapeDoubleQuoted(val)}"),');
    } else {
      final helperName = 'm$helperIdx';
      helperIdx++;
      final sig = params.join(', ');
      final body = _escapeDoubleQuoted(val, interpolatePlaceholders: true);
      helpers.add('  static String $helperName($sig) => "$body";');
      entries.add('    "$key": $helperName,');
    }
  }

  final helperBlock = helpers.isEmpty ? '' : '\n${helpers.join('\n')}\n';
  return '''// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that provides messages for a $locale locale. All the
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
  String get localeName => '$locale';
$helperBlock
  final messages = _notInlinedMessages(_notInlinedMessages);
  static Map<String, Function> _notInlinedMessages(_) => <String, Function>{
${entries.join('\n')}
  };
}
''';
}

String _buildMessagesAllFile(List<String> locales) {
  final imports = [for (final l in locales) "import 'messages_$l.dart' as messages_$l;"].join('\n');
  final deferred = [for (final l in locales) "  '$l': () => new SynchronousFuture(null),"].join('\n');
  final cases = [
    for (final l in locales) "    case '$l':\n      return messages_$l.messages;",
  ].join('\n');

  return '''// DO NOT EDIT. This is code generated via package:intl/generate_localized.dart
// This is a library that looks up messages for specific locales by
// delegating to the appropriate library.

// Ignore issues from commonly used lints in this file.
// ignore_for_file:implementation_imports, file_names, unnecessary_new
// ignore_for_file:unnecessary_brace_in_string_interps, directives_ordering
// ignore_for_file:argument_type_not_assignable, invalid_assignment
// ignore_for_file:prefer_single_quotes, prefer_generic_function_type_aliases
// ignore_for_file:comment_references

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:intl/message_lookup_by_library.dart';
import 'package:intl/src/intl_helpers.dart';

$imports

typedef Future<dynamic> LibraryLoader();
Map<String, LibraryLoader> _deferredLibraries = {
$deferred
};

MessageLookupByLibrary? _findExact(String localeName) {
  switch (localeName) {
$cases
    default:
      return null;
  }
}

/// User programs should call this before using [localeName] for messages.
Future<bool> initializeMessages(String localeName) {
  var availableLocale = Intl.verifiedLocale(
    localeName,
    (locale) => _deferredLibraries[locale] != null,
    onFailure: (_) => null,
  );
  if (availableLocale == null) {
    return new SynchronousFuture(false);
  }
  var lib = _deferredLibraries[availableLocale];
  lib == null ? new SynchronousFuture(false) : lib();
  initializeInternalMessageLookup(() => new CompositeMessageLookup());
  messageLookup.addLocale(availableLocale, _findGeneratedMessagesFor);
  return new SynchronousFuture(true);
}

bool _messagesExistFor(String locale) {
  try {
    return _findExact(locale) != null;
  } catch (e) {
    return false;
  }
}

MessageLookupByLibrary? _findGeneratedMessagesFor(String locale) {
  var actualLocale = Intl.verifiedLocale(
    locale,
    _messagesExistFor,
    onFailure: (_) => null,
  );
  if (actualLocale == null) return null;
  return _findExact(actualLocale);
}
''';
}

String _buildL10nClassFile(List<String> locales, List<String> keys, Map<String, dynamic> baseMap) {
  final getters = <String>[];
  for (final key in keys) {
    final val = (baseMap[key] ?? '').toString();
    final params = _extractPlaceholders(val);
    final doc = _escapeDocComment(val);
    if (params.isEmpty) {
      final msg = _escapeSingleQuoted(val);
      getters.add('''  /// `$doc`
  String get $key {
    return Intl.message('$msg', name: '$key', desc: '', args: []);
  }''');
    } else {
      final sig = [for (final p in params) 'Object $p'].join(', ');
      final args = params.join(', ');
      final msg = _escapeSingleQuoted(val, interpolatePlaceholders: true);
      getters.add('''  /// `$doc`
  String $key($sig) {
    return Intl.message(
      '$msg',
      name: '$key',
      desc: '',
      args: [$args],
    );
  }''');
    }
  }

  final localeEntries = [
    for (final l in locales)
      l.contains('_')
          ? "      Locale.fromSubtags(languageCode: '${l.split('_').first}', countryCode: '${l.split('_').last}'),"
          : "      Locale.fromSubtags(languageCode: '$l'),",
  ].join('\n');

  return '''// GENERATED CODE - DO NOT MODIFY BY HAND
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'intl/messages_all.dart';

// **************************************************************************
// Generator: Flutter Intl IDE plugin / tool/generate_l10n.dart
// **************************************************************************

// ignore_for_file: non_constant_identifier_names, lines_longer_than_80_chars
// ignore_for_file: join_return_with_assignment, prefer_final_in_for_each
// ignore_for_file: avoid_redundant_argument_values, avoid_escaping_inner_quotes
// ignore_for_file: unnecessary_brace_in_string_interps

class S {
  S();

  static S? _current;

  static S get current => _current ??= S();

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

${getters.join('\n\n')}
}

class AppLocalizationDelegate extends LocalizationsDelegate<S> {
  const AppLocalizationDelegate();

  List<Locale> get supportedLocales {
    return const <Locale>[
$localeEntries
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
''';
}
