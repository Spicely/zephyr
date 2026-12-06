// ignore_for_file: avoid_print

import 'dart:io';

Future<void> main(List<String> args) async {
  final effectiveArgs = args.isEmpty ? ['-f', 'flutter_launcher_icons.yaml'] : args;
  final process = await Process.start(
    'dart',
    ['run', 'flutter_launcher_icons', ...effectiveArgs],
    runInShell: true,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (code != 0) exit(code);

  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!await manifest.exists()) return;

  final content = await manifest.readAsString();
  final updated = content.replaceAll(RegExp(r'android:icon="@mipmap/[^"]+"'), r'android:icon="${icon}"');
  if (updated != content) {
    await manifest.writeAsString(updated);
    print('Restored android:icon="\${icon}" in AndroidManifest.xml');
  }
}
