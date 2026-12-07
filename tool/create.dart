// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

const _paymentRegistry = <String, ({String template, String pubPackage})>{
  'alipay': (template: 'alipay_service.dart', pubPackage: 'tobias'),
  'wechat': (template: 'wechat_pay_service.dart', pubPackage: 'fluwx'),
  'iap': (template: 'iap_service.dart', pubPackage: 'in_app_purchase'),
};

Future<void> main(List<String> args) async {
  if (args.contains('-h') || args.contains('--help')) {
    _printUsage();
    return;
  }

  final flags = _parseArgs(args);
  final interactive = flags.positional.isEmpty && flags.map.isEmpty;

  final rawTarget = flags.positional.firstOrNull ?? _prompt('目标目录或项目名', '../my_app');
  final targetDir = Directory(rawTarget).absolute;
  final templateRoot = File.fromUri(Platform.script).parent.parent.absolute;

  if (targetDir.path == templateRoot.path) {
    stderr.writeln('错误：目标目录不能是当前 Zephyr 母版仓库本身。');
    exit(1);
  }

  final rawName = flags.map['name'] ?? targetDir.uri.pathSegments.where((s) => s.isNotEmpty).last;
  final projectName = _toSnakeCase(rawName);
  final org = flags.map['org'] ?? (interactive ? _prompt('组织域名 (org)', 'com.example') : 'com.example');
  final displayName = flags.map['display-name'] ?? (interactive ? _prompt('应用显示名称', _toTitle(projectName)) : _toTitle(projectName));
  final flavor = _toSnakeCase(flags.map['flavor'] ?? (interactive ? _prompt('渠道/签名 Flavor', projectName) : projectName));
  final platforms = flags.map['platforms'] ?? (interactive ? _prompt('目标平台 (逗号分隔)', 'android,ios') : 'android,ios');
  final channelAndroid = flags.map['channel-android'] ?? 'DLXJJL001';
  final channelIos = flags.map['channel-ios'] ?? 'DNXJ2IOS';
  final appIdAndroid = flags.map['id-android'] ?? '45';
  final appIdIos = flags.map['id-ios'] ?? '46';
  final rawPayments = flags.map['payments'] ?? (interactive ? _prompt('可选支付模块 (none 或 alipay,wechat,iap)', 'none') : 'none');

  final selectedPayments = rawPayments
      .split(',')
      .map((s) => s.trim().toLowerCase())
      .where(_paymentRegistry.containsKey)
      .toSet();
  final platformSet = platforms.split(',').map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet();

  print('\n==> 1/5 初始化原生平台宿主 ($platforms)...');
  await targetDir.create(recursive: true);
  final createRes = await Process.run(
    'flutter',
    ['create', '.', '--org', org, '--project-name', projectName, '--platforms', platformSet.join(',')],
    workingDirectory: targetDir.path,
    runInShell: true,
  );
  if (createRes.exitCode != 0) {
    stderr.writeln(createRes.stderr);
    exit(createRes.exitCode);
  }

  // 移除 flutter create 默认计数器测试，保证零多余文件
  final widgetTest = File('${targetDir.path}/test/widget_test.dart');
  if (await widgetTest.exists()) await widgetTest.delete();

  print('==> 2/5 同步 Zephyr 核心架构与静态资源...');
  final targetLib = Directory('${targetDir.path}/lib');
  if (await targetLib.exists()) await targetLib.delete(recursive: true);

  for (final dirName in ['lib', 'assets', 'config', '.vscode', '.agent']) {
    await _copyDirectory(
      Directory('${templateRoot.path}/$dirName'),
      Directory('${targetDir.path}/$dirName'),
      transformText: (text) => _rebrand(text, projectName, displayName, flavor),
    );
  }

  for (final fileName in ['pubspec.yaml', 'analysis_options.yaml', 'flutter_launcher_icons.yaml', 'flutter_native_splash.yaml', 'distribute_options.yaml', '.gitignore']) {
    final src = File('${templateRoot.path}/$fileName');
    if (!await src.exists()) continue;
    final dst = File('${targetDir.path}/$fileName');
    await dst.writeAsString(_rebrand(await src.readAsString(), projectName, displayName, flavor));
  }

  // 仅拷贝工具生成脚本，不拷贝 create.dart 与 templates/ 母版目录
  for (final scriptName in ['generate_icons.dart', 'generate_l10n.dart']) {
    final srcScript = File('${templateRoot.path}/tool/$scriptName');
    if (await srcScript.exists()) {
      final dstScript = File('${targetDir.path}/tool/$scriptName');
      await dstScript.parent.create(recursive: true);
      await srcScript.copy(dstScript.path);
    }
  }

  if (platformSet.contains('macos')) {
    await _copyDirectory(
      Directory('${templateRoot.path}/macos/packaging'),
      Directory('${targetDir.path}/macos/packaging'),
      transformText: (t) => _rebrand(t, projectName, displayName, flavor),
    );
    await _configureMacos(targetDir.path);
  }
  if (platformSet.contains('windows')) {
    await _copyDirectory(
      Directory('${templateRoot.path}/windows/packaging'),
      Directory('${targetDir.path}/windows/packaging'),
      transformText: (t) => _rebrand(t, projectName, displayName, flavor),
    );
  }

  await _writeEnvFiles(targetDir.path, displayName, channelAndroid, channelIos, appIdAndroid, appIdIos);

  if (selectedPayments.isNotEmpty) {
    print('==> 3/5 按需注入支付模块 (${selectedPayments.join(', ')})...');
    await _injectPayments(templateRoot.path, targetDir.path, selectedPayments);
  } else {
    print('==> 3/5 未选择支付模块，保持零冗余依赖...');
  }

  if (platformSet.contains('android')) {
    print('==> 4/5 配置 Android 签名与独立 flavor.gradle.kts...');
    await _configureAndroid(templateRoot.path, targetDir.path, org, projectName, displayName, flavor, channelAndroid);
  }

  print('==> 5/5 拉取依赖并生成应用图标...');
  await Process.run('flutter', ['pub', 'get'], workingDirectory: targetDir.path, runInShell: true);
  await Process.run('dart', ['tool/generate_icons.dart'], workingDirectory: targetDir.path, runInShell: true);

  print('\n✨ 项目创建完成：${targetDir.path}');
  print('   cd ${targetDir.path} && flutter run --dart-define-from-file=config/dev.json');
}

Future<void> _writeEnvFiles(String targetPath, String displayName, String chAnd, String chIos, String idAnd, String idIos) async {
  const encoder = JsonEncoder.withIndent('  ');
  await File('$targetPath/config/dev.json').writeAsString('${encoder.convert({
    'APP_ENV': 'dev',
    'APP_NAME': '$displayName Dev',
    'BASE_URL': 'https://dev-api.example.com',
    'CHANNEL_ANDROID': chAnd,
    'CHANNEL_IOS': chIos,
    'APP_ID_ANDROID': idAnd,
    'APP_ID_IOS': idIos,
  })}\n');
  await File('$targetPath/config/prod.json').writeAsString('${encoder.convert({
    'APP_ENV': 'prod',
    'APP_NAME': displayName,
    'BASE_URL': 'https://api.example.com',
    'CHANNEL_ANDROID': chAnd,
    'CHANNEL_IOS': chIos,
    'APP_ID_ANDROID': idAnd,
    'APP_ID_IOS': idIos,
  })}\n');
}

Future<void> _injectPayments(String templateRoot, String targetPath, Set<String> payments) async {
  final outDir = Directory('$targetPath/lib/core/payments');
  await outDir.create(recursive: true);

  final pubspecFile = File('$targetPath/pubspec.yaml');
  var pubspec = await pubspecFile.readAsString();

  for (final key in payments) {
    final spec = _paymentRegistry[key]!;
    await File('$templateRoot/tool/templates/payments/${spec.template}').copy('${outDir.path}/${spec.template}');
    if (!RegExp('^\\s+${spec.pubPackage}:', multiLine: true).hasMatch(pubspec)) {
      pubspec = pubspec.replaceFirst('  easy_refresh:', '  easy_refresh:\n  ${spec.pubPackage}:');
    }
  }
  await pubspecFile.writeAsString(pubspec);
}

Future<void> _configureMacos(String targetPath) async {
  for (final name in ['DebugProfile.entitlements', 'Release.entitlements']) {
    final file = File('$targetPath/macos/Runner/$name');
    if (!await file.exists()) continue;
    final xml = await file.readAsString();
    if (!xml.contains('com.apple.security.network.client')) {
      await file.writeAsString(
        xml.replaceFirst(
          '</dict>',
          '\t<key>com.apple.security.network.client</key>\n\t<true/>\n</dict>',
        ),
      );
    }
  }
}

Future<void> _configureAndroid(String templateRoot, String targetPath, String org, String snakeName, String displayName, String flavor, String channel) async {
  final androidAppDir = '$targetPath/android/app';
  final keystoreName = '$flavor.jks';
  final keyRes = await Process.run('keytool', [
    '-genkeypair', '-v', '-keystore', keystoreName, '-alias', flavor, '-keyalg', 'RSA',
    '-keysize', '2048', '-validity', '10000', '-storepass', '123456', '-keypass', '123456',
    '-dname', 'CN=$org, OU=$flavor, O=$org, L=Unknown, ST=Unknown, C=CN',
  ], workingDirectory: androidAppDir);
  if (keyRes.exitCode != 0) {
    final fallback = File('$templateRoot/tool/templates/default_keystore.jks');
    if (await fallback.exists()) await fallback.copy('$androidAppDir/$keystoreName');
  }

  final safeName = displayName.replaceAll('"', r'\"');
  await File('$androidAppDir/flavor.gradle.kts').writeAsString('''
configure<com.android.build.gradle.internal.dsl.BaseAppModuleExtension> {
    signingConfigs {
        maybeCreate("$flavor").apply {
            storeFile = file("$keystoreName")
            storePassword = System.getenv("KEYSTORE_PASSWORD") ?: "123456"
            keyAlias = System.getenv("KEY_ALIAS") ?: "$flavor"
            keyPassword = System.getenv("KEY_PASSWORD") ?: "123456"
        }
    }
    packaging {
        dex { useLegacyPackaging = true }
        jniLibs {
            pickFirsts += setOf("**/libc++_shared.so", "**/libfbjni.so", "**/libjsc.so")
            useLegacyPackaging = true
        }
    }
    buildTypes {
        getByName("debug") { signingConfig = signingConfigs.getByName("$flavor") }
        getByName("release") {
            ndk { abiFilters.clear(); abiFilters.addAll(listOf("arm64-v8a", "armeabi-v7a")) }
            signingConfig = signingConfigs.getByName("$flavor")
            manifestPlaceholders["applicationName"] = "android.app.Application"
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            isMinifyEnabled = true
            isShrinkResources = true
        }
    }
    flavorDimensions += "version"
    productFlavors {
        maybeCreate("$flavor").apply {
            dimension = "version"
            applicationId = "$org.$snakeName"
            manifestPlaceholders += mapOf("CHANNEL_VALUE" to "$channel", "appName" to "$safeName", "icon" to "@mipmap/launcher_icon")
            resValue("string", "app_logo", "launcher_icon")
            resValue("mipmap", "app_logo", "@mipmap/launcher_icon")
            signingConfig = signingConfigs.getByName("$flavor")
        }
    }
}
''');

  final ktsFile = File('$androidAppDir/build.gradle.kts');
  if (await ktsFile.exists()) {
    final kts = await ktsFile.readAsString();
    if (!kts.contains('flavor.gradle.kts')) {
      await ktsFile.writeAsString('$kts\napply(from = "flavor.gradle.kts")\n');
    }
  }

  final manifestFile = File('$androidAppDir/src/main/AndroidManifest.xml');
  if (await manifestFile.exists()) {
    var xml = (await manifestFile.readAsString())
        .replaceAll(RegExp(r'android:label="[^"]*"'), r'android:label="${appName}"')
        .replaceAll(RegExp(r'android:icon="[^"]*"'), r'android:icon="${icon}"');
    if (!xml.contains('android.permission.CAMERA')) {
      const perms = ['INTERNET', 'READ_MEDIA_IMAGES', 'READ_MEDIA_AUDIO', 'READ_MEDIA_VIDEO', 'CAMERA', 'RECORD_AUDIO', 'REQUEST_INSTALL_PACKAGES'];
      final block = [
        for (final p in perms) '    <uses-permission android:name="android.permission.$p" />',
        '    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />',
      ].join('\n');
      xml = xml.replaceFirstMapped(RegExp(r'<manifest[^>]*>'), (m) => '${m.group(0)}\n$block');
    }
    await manifestFile.writeAsString(xml);
  }
}

Future<void> _copyDirectory(Directory src, Directory dst, {String Function(String)? transformText}) async {
  if (!await src.exists()) return;
  const textExts = {'dart', 'yaml', 'json', 'md', 'arb', 'xml', 'plist'};
  await for (final entity in src.list(recursive: true, followLinks: false)) {
    if (entity is! File || entity.path.endsWith('.DS_Store')) continue;
    final rel = entity.path.substring(src.path.length + 1);
    final out = File('${dst.path}/$rel');
    await out.parent.create(recursive: true);
    final ext = rel.contains('.') ? rel.split('.').last.toLowerCase() : '';
    if (transformText != null && textExts.contains(ext)) {
      await out.writeAsString(transformText(await entity.readAsString()));
    } else {
      await entity.copy(out.path);
    }
  }
}

String _rebrand(String content, String snakeName, String displayName, String flavor) => content
    .replaceAll('name: zephyr', 'name: $snakeName')
    .replaceAll('package:zephyr/', 'package:$snakeName/')
    .replaceAll('zephyr_database', '${snakeName}_database')
    .replaceAll('flavor: zephyr', 'flavor: $flavor')
    .replaceAll('--flavor zephyr', '--flavor $flavor')
    .replaceAll('zephyr.app', '$snakeName.app')
    .replaceAll('title: zephyr', 'title: $snakeName')
    .replaceAll('display_name: zephyr', 'display_name: $displayName')
    .replaceAll("defaultValue: 'Zephyr'", "defaultValue: '$displayName'")
    .replaceAll('\n    - tool/templates/**', '');

String _prompt(String label, String defaultValue) {
  stdout.write('$label [$defaultValue]: ');
  final line = stdin.readLineSync()?.trim();
  return (line == null || line.isEmpty) ? defaultValue : line;
}

({List<String> positional, Map<String, String> map}) _parseArgs(List<String> args) {
  final pos = <String>[];
  final map = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    if (a.startsWith('--')) {
      final eq = a.indexOf('=');
      if (eq != -1) {
        map[a.substring(2, eq)] = a.substring(eq + 1);
      } else if (i + 1 < args.length && !args[i + 1].startsWith('--')) {
        map[a.substring(2)] = args[++i];
      } else {
        map[a.substring(2)] = 'true';
      }
    } else {
      pos.add(a);
    }
  }
  return (positional: pos, map: map);
}

String _toSnakeCase(String s) => s
    .trim()
    .replaceAllMapped(RegExp(r'(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])'), (_) => '_')
    .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
    .replaceAll(RegExp(r'_+'), '_')
    .replaceAll(RegExp(r'^_|_$'), '')
    .toLowerCase();

String _toTitle(String snake) =>
    snake.split('_').where((w) => w.isNotEmpty).map((w) => '${w[0].toUpperCase()}${w.substring(1)}').join(' ');

void _printUsage() {
  print('''
Zephyr Project Scaffolder (Zero-Mason)

交互式创建：
  dart run tool/create.dart

命令行一键创建：
  dart run tool/create.dart ../my_app \\
    --org com.acme \\
    --display-name "Acme App" \\
    --flavor acme \\
    --platforms android,ios \\
    --payments alipay,wechat,iap
''');
}
