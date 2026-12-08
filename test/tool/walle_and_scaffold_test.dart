import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'tool/create.dart scaffolds AGP 9 flavor, scripts, rebrand, and pure-Kotlin Walle reader',
    () async {
      final repoRoot = Directory.current.absolute.path;
      final tmpDir = await Directory.systemTemp.createTemp('zephyr_scaffold_test_');
      final appDir = p.join(tmpDir.path, 'demo_app');

      try {
        final createRes = await Process.run(
          'dart',
          [
            'run',
            'tool/create.dart',
            appDir,
            '--org',
            'com.acme',
            '--display-name',
            'Acme App',
            '--flavor',
            'acme',
            '--platforms',
            'android,ios',
            '--channel-android',
            'ACME01',
            '--id-android',
            '88',
          ],
          workingDirectory: repoRoot,
          runInShell: true,
        );
        expect(
          createRes.exitCode,
          0,
          reason: 'create.dart failed:\nSTDOUT:\n${createRes.stdout}\nSTDERR:\n${createRes.stderr}',
        );

        // 1. Multi-env JSON configs
        for (final envName in ['dev', 'test', 'prod']) {
          final cfgFile = File(p.join(appDir, 'config', '$envName.json'));
          expect(cfgFile.existsSync(), isTrue, reason: 'Missing config/$envName.json');
          final jsonMap = jsonDecode(cfgFile.readAsStringSync()) as Map<String, dynamic>;
          expect(jsonMap['APP_ENV'], envName);
          expect(jsonMap['BASE_URL'], isA<String>());
        }
        final prodJson = jsonDecode(File(p.join(appDir, 'config', 'prod.json')).readAsStringSync()) as Map<String, dynamic>;
        expect(prodJson['APP_NAME'], 'Acme App');
        expect(prodJson['CHANNEL_ANDROID'], 'ACME01');
        expect(prodJson['APP_ID_ANDROID'], '88');

        // 2. Scripts copied, executable on POSIX, and surgically rebranded
        final buildSh = File(p.join(appDir, 'scripts', 'build_and_notify_apk.sh'));
        expect(buildSh.existsSync(), isTrue, reason: 'scripts/build_and_notify_apk.sh should be copied');
        if (!Platform.isWindows) {
          final mode = buildSh.statSync().mode;
          expect(mode & 0x49, isNonZero, reason: 'build_and_notify_apk.sh should be executable');
        }
        final buildShText = buildSh.readAsStringSync();
        expect(buildShText, contains('FLAVOR="acme"'));
        expect(buildShText, contains('OBS_PROJECT="demo_app"'));
        expect(buildShText, contains('APP_DISPLAY_NAME="Acme App"'));

        final tasksJsonText = File(p.join(appDir, '.vscode', 'tasks.json')).readAsStringSync();
        expect(tasksJsonText, contains('--flavor acme'));
        expect(tasksJsonText, contains('编译 Acme App '));
        expect(tasksJsonText, contains('build/app/outputs/apk/acme/release'));

        // 3. Rebrand safety: preserve zephyr/walle channel & ZephyrCore/ZephyrApp identifiers
        final ioAdapterText = File(p.join(appDir, 'lib', 'core', 'platform', 'platform_adapter_io.dart')).readAsStringSync();
        expect(ioAdapterText, contains("MethodChannel('zephyr/walle')"));
        final zephyrCoreText = File(p.join(appDir, 'lib', 'core', 'zephyr.dart')).readAsStringSync();
        expect(zephyrCoreText, contains('class ZephyrCore'));
        final mainDartText = File(p.join(appDir, 'lib', 'main.dart')).readAsStringSync();
        expect(mainDartText, contains('class ZephyrApp'));

        // 4. AGP 9.3.1 flavor.gradle.kts (no BaseAppModuleExtension / ApkVariantOutputImpl)
        final flavorGradle = File(p.join(appDir, 'android', 'app', 'flavor.gradle.kts'));
        expect(flavorGradle.existsSync(), isTrue);
        final flavorGradleText = flavorGradle.readAsStringSync();
        expect(flavorGradleText, contains('com.android.build.api.dsl.ApplicationExtension'));
        expect(flavorGradleText, isNot(contains('BaseAppModuleExtension')));
        expect(flavorGradleText, isNot(contains('ApkVariantOutputImpl')));
        expect(flavorGradleText, contains('resValues = true'));
        expect(flavorGradleText, contains('checkReleaseBuilds = false'));
        expect(flavorGradleText, contains('ApplicationAndroidComponentsExtension'));
        expect(flavorGradleText, contains('tasks.matching'));
        expect(flavorGradleText, isNot(contains('afterEvaluate')));

        // 5. Pure-Kotlin WalleChannelHandler.kt + MainActivity.kt wiring
        final kotlinPkgDir = p.join(appDir, 'android', 'app', 'src', 'main', 'kotlin', 'com', 'acme', 'demo_app');
        final walleKt = File(p.join(kotlinPkgDir, 'WalleChannelHandler.kt'));
        final mainActivityKt = File(p.join(kotlinPkgDir, 'MainActivity.kt'));
        expect(walleKt.existsSync(), isTrue, reason: 'Missing WalleChannelHandler.kt');
        expect(mainActivityKt.existsSync(), isTrue, reason: 'Missing MainActivity.kt');
        final walleKtText = walleKt.readAsStringSync();
        expect(walleKtText, contains('package com.acme.demo_app'));
        expect(walleKtText, contains('"zephyr/walle"'));
        expect(walleKtText, contains('0x71777777'));
        final mainActivityText = mainActivityKt.readAsStringSync();
        expect(mainActivityText, contains('WalleChannelHandler.register'));

        // 6. Generated project passes flutter analyze (excluding pre-existing l10n info if copied)
        final analyzeRes = await Process.run(
          'flutter',
          ['analyze', 'lib/core', 'lib/main.dart'],
          workingDirectory: appDir,
          runInShell: true,
        );
        expect(
          analyzeRes.exitCode,
          0,
          reason: 'flutter analyze failed in generated app:\n${analyzeRes.stdout}\n${analyzeRes.stderr}',
        );

        // 7. Kotlin JVM unit test verifying AGP 9.3.1 Gradle compilation + Walle Signing Block edge cases
        final unitTestFile = File(
          p.join(appDir, 'android', 'app', 'src', 'test', 'kotlin', 'com', 'acme', 'demo_app', 'WalleChannelReaderUnitTest.kt'),
        );
        await unitTestFile.parent.create(recursive: true);
        await unitTestFile.writeAsString(_kotlinWalleUnitTestSource);

        // Ensure junit4 testImplementation is present for JVM unit test in temp app
        final buildGradleKts = File(p.join(appDir, 'android', 'app', 'build.gradle.kts'));
        await buildGradleKts.writeAsString(
          '${buildGradleKts.readAsStringSync()}\ndependencies { testImplementation("junit:junit:4.13.2") }\n',
        );

        final gradleEnv = Map<String, String>.from(Platform.environment);
        if ((gradleEnv['ANDROID_HOME'] ?? '').isEmpty && (gradleEnv['ANDROID_SDK_ROOT'] ?? '').isEmpty) {
          final home = Platform.environment['HOME'] ?? '';
          for (final candidate in [p.join(home, 'Library', 'Android', 'sdk'), p.join(home, 'Android', 'Sdk')]) {
            if (Directory(candidate).existsSync()) {
              gradleEnv['ANDROID_HOME'] = candidate;
              break;
            }
          }
        }

        final gradleRes = await Process.run(
          Platform.isWindows ? 'gradlew.bat' : './gradlew',
          [':app:testAcmeDebugUnitTest', ':app:assembleAcmeDebug', '--no-daemon'],
          workingDirectory: p.join(appDir, 'android'),
          environment: gradleEnv,
          runInShell: true,
        );
        expect(
          gradleRes.exitCode,
          0,
          reason: 'Gradle AGP 9 / Kotlin Walle test failed:\nSTDOUT:\n${gradleRes.stdout}\nSTDERR:\n${gradleRes.stderr}',
        );

        final debugApkDir = Directory(p.join(appDir, 'build', 'app', 'outputs', 'apk', 'acme', 'debug'));
        final debugApkFiles = debugApkDir.existsSync()
            ? debugApkDir.listSync().whereType<File>().toList()
            : <File>[];
        final namePattern = RegExp(r'^acme_\([^)]+\)_\[com\.acme\.demo_app\]_\d+_debug\.apk$');
        final renamedApk = debugApkFiles.where((f) => namePattern.hasMatch(p.basename(f.path))).firstOrNull;
        expect(
          renamedApk != null && renamedApk.lengthSync() > 0,
          isTrue,
          reason:
              'Expected renamed APK matching ${namePattern.pattern}. Actual files in ${debugApkDir.path}: ${debugApkFiles.map((e) => p.basename(e.path)).toList()}',
        );
      } finally {
        if (tmpDir.existsSync()) {
          await tmpDir.delete(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}

const _kotlinWalleUnitTestSource = r'''
package com.acme.demo_app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.charset.StandardCharsets

class WalleChannelReaderUnitTest {

    private fun buildFakeApk(wallePayload: ByteArray?, zipComment: ByteArray = ByteArray(0)): File {
        val file = File.createTempFile("walle_test_", ".apk")
        file.deleteOnExit()

        val out = ByteArrayOutputStream()
        // Fake ZIP entry bytes before Signing Block
        val prefix = "PK\u0003\u0004dummy_entry_bytes".toByteArray(StandardCharsets.UTF_8)
        out.write(prefix)

        if (wallePayload != null) {
            val pairLen = 4L + wallePayload.size.toLong()
            val pairsBytes = ByteBuffer.allocate(8 + 4 + wallePayload.size)
                .order(ByteOrder.LITTLE_ENDIAN)
                .putLong(pairLen)
                .putInt(0x71777777)
                .put(wallePayload)
                .array()
            val blockSizeField = pairsBytes.size.toLong() + 8L + 16L
            val signingBlock = ByteBuffer.allocate(8 + pairsBytes.size + 8 + 16)
                .order(ByteOrder.LITTLE_ENDIAN)
                .putLong(blockSizeField)
                .put(pairsBytes)
                .putLong(blockSizeField)
                .put("APK Sig Block 42".toByteArray(StandardCharsets.US_ASCII))
                .array()
            out.write(signingBlock)
        }

        val centralDirOffset = out.size()
        // Minimal fake Central Directory record
        val cd = byteArrayOf(0x50, 0x4b, 0x01, 0x02, 0x00, 0x00, 0x00, 0x00)
        out.write(cd)

        // End of Central Directory (22 bytes + comment)
        val eocd = ByteBuffer.allocate(22 + zipComment.size)
            .order(ByteOrder.LITTLE_ENDIAN)
            .putInt(0x06054b50) // EOCD magic
            .putShort(0) // disk number
            .putShort(0) // start disk
            .putShort(1) // entries on disk
            .putShort(1) // total entries
            .putInt(cd.size) // CD size
            .putInt(centralDirOffset) // CD offset
            .putShort(zipComment.size.toShort()) // comment len
            .put(zipComment)
            .array()
        out.write(eocd)

        file.writeBytes(out.toByteArray())
        return file
    }

    @Test
    fun parsesValidWalleSigningBlock() {
        val json = """{"channel":"CH_WALLE_01","projectId":"99","domain":"https://api.walle.cn","uid":"u42"}"""
        val apk = buildFakeApk(json.toByteArray(StandardCharsets.UTF_8))
        val parsed = WalleChannelHandler.parseApkFile(apk)
        assertEquals("CH_WALLE_01", parsed["channel"])
        assertEquals("99", parsed["projectId"])
        assertEquals("https://api.walle.cn", parsed["domain"])
        assertEquals("u42", parsed["uid"])
    }

    @Test
    fun parsesValidWalleSigningBlockWithNonZeroZipComment() {
        val json = """{"channel":"CH_COMMENT","projectId":50,"domain":"https://c.example.cn\/v1","uid":null}"""
        val comment = "signed-with-comment-padding-1234567890".toByteArray(StandardCharsets.UTF_8)
        val apk = buildFakeApk(json.toByteArray(StandardCharsets.UTF_8), zipComment = comment)
        val parsed = WalleChannelHandler.parseApkFile(apk)
        assertEquals("CH_COMMENT", parsed["channel"])
        assertEquals("50", parsed["projectId"])
        assertEquals("https://c.example.cn/v1", parsed["domain"])
        assertEquals("", parsed["uid"])
    }

    @Test
    fun returnsEmptyMapWhenSigningBlockMissing() {
        val apk = buildFakeApk(wallePayload = null)
        val parsed = WalleChannelHandler.parseApkFile(apk)
        assertTrue(parsed.isEmpty())
    }

    @Test
    fun returnsEmptyMapWhenPayloadMalformedJson() {
        val apk = buildFakeApk("{not valid json!!!".toByteArray(StandardCharsets.UTF_8))
        val parsed = WalleChannelHandler.parseApkFile(apk)
        assertTrue(parsed.isEmpty())
    }
}
''';
