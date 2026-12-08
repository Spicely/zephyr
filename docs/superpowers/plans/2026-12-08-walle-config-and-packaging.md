# Zephyr Walle Config Override & Multi-Packaging Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Android Walle APK Signing Block runtime config overrides (`domain`, `channel`, `projectId`, `uid`), AGP 9.3.1 native Android packaging/Walle scaffolding in `tool/create.dart`, multi-environment build tasks, and sanitized generic OBS upload + DingTalk notification script templates to `zephyr`.

**Architecture:** `lib/core/platform/` exposes a Web-safe `readWalleChannelInfo()` bridge calling `MethodChannel('zephyr/walle')` once on Android only. `AppConfig.init()` runs inside `ZephyrCore.init()` before `apis.init()`, validates and caches Walle overrides with compile-time fallbacks, and feeds `ApiService`. `tool/create.dart` scaffolds AGP 9.3.1 `ApplicationExtension` Gradle config, a zero-dependency pure-Kotlin Walle V2/V3 Signing Block (`0x71777777`) reader in `WalleChannelHandler.kt`, multi-env `config/{dev,test,prod}.json`, `.vscode/tasks.json`, and parameterized `scripts/`.

**Tech Stack:** Dart 3.7+ / Flutter 3.50+, Dio, Kotlin + Android Gradle Plugin 9.3.1 (`ApplicationExtension`), Bash / PowerShell / Python 3 (`esdk-obs-python==3.26.6`).

**Spec:** [2026-12-08-walle-config-and-packaging-design.md](../specs/2026-12-08-walle-config-and-packaging-design.md)

## Global Constraints

- Only Android Walle APK Signing Block overrides are supported (no remote HTTP config override layer).
- Zero external Walle Maven dependency and zero JCenter repositories; Walle `0x71777777` JSON reading must be implemented in pure Kotlin stdlib + `org.json.JSONObject`.
- Android Gradle configuration must target AGP 9.3.1 (`com.android.build.api.dsl.ApplicationExtension`, `android.newDsl=true`) without `BaseAppModuleExtension`, `applicationVariants`, or `ApkVariantOutputImpl`, and keep AGP default V2+V3 signing enabled.
- Web / iOS / macOS / Windows builds must never import `dart:io` outside `platform_adapter_io.dart` and must never crash when `zephyr/walle` is unavailable.
- No real AK/SK, OBS bucket/domain, DingTalk webhook token, or phone numbers may appear in committed files; local secret files (`scripts/.obs.env`, `scripts/.notify.env`, `scripts/obs_credentials.csv`, `scripts/.venv-obs/`, `scripts/__pycache__/`) must be gitignored.
- `tool/create.dart` rebrand must never alter `zephyr/walle`, `ZephyrCore`, or `ZephyrApp`.

## Review Focus

- Malformed Walle `domain` (non-HTTP/HTTPS scheme, missing host, or whitespace-only) must be ignored and fall back to `localBaseUrl` rather than breaking `Dio.options.baseUrl` (pinned in Task 1).
- ZIP APK with non-zero EOCD comment, missing APK Signing Block (unsigned/debug APK), or malformed/`null` JSON fields inside `0x71777777` must return empty values without throwing (pinned in Task 3).
- `scripts/obs_apk_upload.py` with missing or placeholder `<YOUR_...>` `OBS_BUCKET`/`OBS_ENDPOINT`/`OBS_DOWNLOAD_BASE_URL` or credentials must fail fast with exit code 1 and actionable guidance (pinned in Task 2).
- `scripts/build_and_notify_apk.{sh,ps1}` without `DINGTALK_WEBHOOK_URL` must complete upload, print the download URL, and skip notification cleanly with exit code 0 (pinned in Task 2).
- `tool/create.dart` rebrand on a custom project name/flavor must rebrand `tasks.json`, `scripts/`, `config/`, `distribute_options.yaml`, `pubspec.yaml`, and `flavor.gradle.kts` while preserving `zephyr/walle`, `ZephyrCore`, and `ZephyrApp` (pinned in Task 3).

---

### Task 1: Dart Walle Runtime Config Override Layer & Network Wiring

**Files:**
- Modify: `lib/core/platform/platform_adapter_stub.dart`
- Modify: `lib/core/platform/platform_adapter_io.dart`
- Modify: `lib/core/config/app_config.dart`
- Modify: `lib/core/zephyr.dart`
- Modify: `lib/core/network/api_service.dart`
- Create: `test/core/app_config_test.dart`

**Interfaces:**
- Consumes: `MethodChannel('zephyr/walle')` method `'getChannelInfo'` returning `Map<String, String>` with optional keys `channel`, `projectId`, `domain`, `uid`.
- Produces:
  - `Future<Map<String, String>> readWalleChannelInfo()` in `lib/core/platform/platform_adapter.dart` (via conditional export)
  - `AppConfig.init({Future<Map<String, String>> Function()? loader})`, `AppConfig.resetForTest()`, `AppConfig.localBaseUrl`, `AppConfig.activeBaseUrl`, `AppConfig.localChannel`, `AppConfig.activeChannel`, `AppConfig.localAppId`, `AppConfig.activeAppId`, `AppConfig.activeProjectId`, `AppConfig.walleUid`, `AppConfig.hasWalleOverride`
  - `RuntimeConfig.baseUrl`, `RuntimeConfig.channel`, `RuntimeConfig.appId`, `RuntimeConfig.uid` on `zephyr.config`

- [ ] **Step 1: Write failing unit tests in `test/core/app_config_test.dart`**

Create `test/core/app_config_test.dart` testing:
1. Default local fallback when loader returns `{}` (`activeBaseUrl == AppConfig.localBaseUrl`, `activeChannel == AppConfig.localChannel`, `activeAppId == AppConfig.localAppId`, `walleUid == ''`, `hasWalleOverride == false`).
2. Full Walle override (`domain: ' https://override.example.org '`, `channel: ' WALLE01 '`, `projectId: ' 99 '`, `uid: ' u123 '`) trims values and sets `activeBaseUrl`, `activeChannel`, `activeAppId`, `activeProjectId`, `walleUid`, `hasWalleOverride == true`.
3. Partial Walle override (empty/whitespace `domain` and `projectId`, valid `channel`) overrides only `activeChannel` and falls back to local `baseUrl` and `appId`.
4. Invalid Walle `domain` values (`'javascript:alert(1)'`, `'ftp://files.example.org'`, `'not-a-url'`, `'https://'`) are ignored and fall back to `AppConfig.localBaseUrl` (Review Focus #1).
5. Throwing loader degrades safely without throwing and falls back to local config.
6. `AppConfig.init()` is idempotent (second call does not invoke loader again until `resetForTest()`).
7. `zephyr.apis.init()` applies `AppConfig.activeBaseUrl` to `client.baseUrl` and returns `{'channel': AppConfig.activeChannel, 'appId': AppConfig.activeAppId}` from `client.headerBuilder!()`.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/core/app_config_test.dart`
Expected: FAIL (missing `AppConfig.init`, `resetForTest`, `activeChannel`, `activeAppId`, `walleUid`, etc.).

- [ ] **Step 3: Implement `readWalleChannelInfo()` in platform adapters**

- In `lib/core/platform/platform_adapter_stub.dart`, add `Future<Map<String, String>> readWalleChannelInfo() async => const <String, String>{};`.
- In `lib/core/platform/platform_adapter_io.dart`, add `MethodChannel('zephyr/walle')` and `Future<Map<String, String>> readWalleChannelInfo()` that returns `const {}` immediately when `!Platform.isAndroid`, otherwise calls `invokeMapMethod<Object?, Object?>('getChannelInfo')`, trims string entries, and catches all errors returning `const {}`.

- [ ] **Step 4: Implement Walle runtime override layer in `lib/core/config/app_config.dart`**

Add compile-time constants (`flavor`, `channel`, `appId` alongside existing constants), static Walle override fields, `init({Future<Map<String, String>> Function()? loader})`, `@visibleForTesting resetForTest()`, strict `http`/`https` + non-empty host validator for `domain`, and getters (`localBaseUrl`, `activeBaseUrl`, `localChannel`, `activeChannel`, `localAppId`, `activeAppId`, `activeProjectId`, `walleUid`, `hasWalleOverride`).

- [ ] **Step 5: Wire `AppConfig.init()` in `lib/core/zephyr.dart` and `lib/core/network/api_service.dart`**

- In `ZephyrCore.init()`, include `AppConfig.init()` inside the `Future.wait([...])` executed before `apis.init()`.
- On `RuntimeConfig`, add read-only getters `baseUrl`, `channel`, `appId`, `uid` delegating to `AppConfig`.
- In `ApiService.init()`, set `client.baseUrl = AppConfig.activeBaseUrl` and return `{'channel': AppConfig.activeChannel, 'appId': AppConfig.activeAppId}` in `client.headerBuilder`.

- [ ] **Step 6: Run tests and static analysis**

Run: `flutter test test/core/app_config_test.dart && flutter analyze`
Expected: All tests PASS and `No issues found!`.

- [ ] **Step 7: Commit Task 1**

```bash
git add lib/core/platform/platform_adapter_stub.dart lib/core/platform/platform_adapter_io.dart lib/core/config/app_config.dart lib/core/zephyr.dart lib/core/network/api_service.dart test/core/app_config_test.dart
git commit -m "feat(config): add Android Walle runtime config override layer"
```

---

### Task 2: Multi-Environment Configs, VS Code Tasks & Generic Packaging Scripts

**Files:**
- Create: `config/test.json`
- Modify: `distribute_options.yaml`
- Modify: `.vscode/launch.json`
- Modify: `.vscode/tasks.json`
- Modify: `.gitignore`
- Create: `scripts/verify_config.py`
- Create: `scripts/obs_apk_upload.py`
- Create: `scripts/requirements-obs.txt`
- Create: `scripts/obs_config.example.env`
- Create: `scripts/obs_credentials.example.csv`
- Create: `scripts/notify_config.example.env`
- Create: `scripts/build_and_notify_apk.sh`
- Create: `scripts/build_and_notify_apk.ps1`
- Create: `test/scripts/test_packaging_scripts.py`

**Interfaces:**
- Consumes: `config/{dev,test,prod}.json` schema (`APP_ENV`, `APP_NAME`, `BASE_URL`, `CHANNEL_ANDROID`, `CHANNEL_IOS`, `APP_ID_ANDROID`, `APP_ID_IOS`).
- Produces:
  - `scripts/verify_config.py --env <env> --config <path> [--allow-example]`
  - `scripts/obs_apk_upload.py [--check-config | --dry-run] [--file <apk>] [--project <name>] [--credentials <csv>] [--endpoint ...] [--bucket ...] [--prefix ...] [--download-base-url ...] [--iam-user ...]`
  - `scripts/build_and_notify_apk.sh` / `.ps1` supporting `--env prod|test|dev`, `--flavor`, `--config`, `--skip-build`, `--skip-notify`, `--check-obs`, `--project`, `--credentials`, `--no-clean`
  - Rebrand-safe tokens in `.vscode/tasks.json`, `.vscode/launch.json`, `distribute_options.yaml`, `scripts/*` consumed by Task 3.

- [ ] **Step 1: Write failing Python unit tests in `test/scripts/test_packaging_scripts.py`**

Create `test/scripts/test_packaging_scripts.py` using `unittest` covering:
1. `verify_config.py`: accepts `https://api.myapp.cn` for prod; rejects `https://api.example.com`, `http://localhost:8080`, `http://127.0.0.1:8086`, `http://192.168.1.10`, `https://dev-api.myapp.cn`, `https://test.myapp.cn` on prod; allows `example.com` only when `--allow-example` or `VERIFY_ALLOW_HOSTS` includes it; allows dev/test URLs when `--env test` or `--env dev`.
2. `obs_apk_upload.py`: fails fast with exit code 1 when `OBS_BUCKET`/`OBS_ENDPOINT`/`OBS_DOWNLOAD_BASE_URL` or AK/SK are missing or `<YOUR_...>` placeholders (Review Focus #3); with valid temp `.obs.env` + fake `.apk` + `--dry-run`, outputs JSON whose `objectKey` matches `^{prefix}/{project}/\d{8}/[0-9a-f]{32}/{filename}$` and `downloadUrl` equals `{download_base_url}/{quoted_object_key}` (preserving parentheses/brackets quoting).
3. Sanitization guard: scans all committed files in `scripts/` to assert no real DingTalk `access_token=` token, no hardcoded Chinese mobile numbers, no `imgeffect`, and no `ttcd` literals exist.
4. `build_and_notify_apk.sh` skip-notify path: with `--skip-build --check-obs` and shell syntax validation, plus a helper test verifying that empty `DINGTALK_WEBHOOK_URL` prints skip notice and exits 0 (Review Focus #4).

- [ ] **Step 2: Run tests to verify they fail**

Run: `python3 -m unittest test/scripts/test_packaging_scripts.py`
Expected: FAIL (`scripts/verify_config.py` / `scripts/obs_apk_upload.py` not found).

- [ ] **Step 3: Create `config/test.json`, update `distribute_options.yaml`, `.vscode/launch.json`, `.vscode/tasks.json`, and `.gitignore`**

- `config/test.json`: `APP_ENV="test"`, `APP_NAME="Zephyr Test"`, `BASE_URL="https://test-api.example.com"`, `CHANNEL_ANDROID="TEST_ANDROID"`, `CHANNEL_IOS="TEST_IOS"`, `APP_ID_ANDROID="50"`, `APP_ID_IOS="51"`.
- `distribute_options.yaml`: add `test` release jobs (`release-test-android`, `release-test-ios`) alongside `dev` and `prod`.
- `.vscode/launch.json`: add `Zephyr (Test)` configuration pointing to `config/test.json`.
- `.vscode/tasks.json`: configure all 8 tasks (测试服 APK、正式服 APK、开发服 APK、正式服 IPA with macOS `open` output dir; 正式服/测试服 APK 上传通知、仅上传最新 APK、检查 OBS 配置 calling `./scripts/build_and_notify_apk.sh` on POSIX and `build_and_notify_apk.ps1` on Windows).
- `.gitignore`: append `scripts/.obs.env`, `scripts/.notify.env`, `scripts/obs_credentials.csv`, `scripts/.venv-obs/`, `scripts/__pycache__/`.

- [ ] **Step 4: Implement generic `scripts/` templates**

- `scripts/verify_config.py`: reads `config/<env>.json`, validates `BASE_URL` scheme/host and rejects placeholder/localhost/private-IP/dev/test hosts for `prod`.
- `scripts/obs_apk_upload.py`: fully generic OBS uploader (defaults empty/placeholder for `OBS_ENDPOINT`, `OBS_BUCKET`, `OBS_DOWNLOAD_BASE_URL`, default `OBS_PREFIX="temp/client-apk"`, `OBS_PROJECT="zephyr"`, optional `OBS_IAM_USER`), loads `~/.huawei_obs/obs.env`, `scripts/.obs.env`, OS env vars, CLI flags, and CSV credentials; builds `{prefix}/{project}/{YYYYMMDD}/{uuid4().hex}/{safe_name}` and quoted `downloadUrl`.
- `scripts/requirements-obs.txt`, `scripts/obs_config.example.env`, `scripts/obs_credentials.example.csv`, `scripts/notify_config.example.env`.
- `scripts/build_and_notify_apk.sh` (`chmod +x`) & `scripts/build_and_notify_apk.ps1`: parameterized defaults (`APP_DISPLAY_NAME="Zephyr"`, `FLAVOR="zephyr"`, `OBS_PROJECT="zephyr"`), reads channel/appId from `config/<env>.json`, runs `verify_config.py` on prod, checks OBS readiness, builds with `--dart-define-from-file=config/<env>.json`, validates fresh APK artifact (checking `build/app/outputs/apk/<flavor>/release` then fallback `build/app/outputs/flutter-apk`), archives to `dist/apks/`, uploads to OBS, loads optional `.notify.env` (`DINGTALK_WEBHOOK_URL`, `DINGTALK_AT_MOBILES`) and skips DingTalk cleanly with exit 0 if webhook is empty or `--skip-notify` is set.

- [ ] **Step 5: Run script syntax and unit tests**

Run: `bash -n scripts/build_and_notify_apk.sh && python3 -m py_compile scripts/obs_apk_upload.py scripts/verify_config.py && python3 -m unittest -v test/scripts/test_packaging_scripts.py`
Expected: All syntax checks and unit tests PASS.

- [ ] **Step 6: Commit Task 2**

```bash
git add config/test.json distribute_options.yaml .vscode/launch.json .vscode/tasks.json .gitignore scripts/ test/scripts/test_packaging_scripts.py
git commit -m "feat(packaging): add multi-env configs, VS Code tasks, and generic upload scripts"
```

---

### Task 3: AGP 9.3.1 Gradle, Pure-Kotlin Walle Reader & Scaffolder Updates (`tool/create.dart`)

**Files:**
- Modify: `tool/create.dart`
- Create: `test/tool/walle_and_scaffold_test.dart`

**Interfaces:**
- Consumes: `scripts/` templates, `config/{dev,test,prod}.json`, `.vscode/tasks.json`, `distribute_options.yaml` from Task 2; `MethodChannel('zephyr/walle')` contract from Task 1.
- Produces:
  - Generated `android/app/flavor.gradle.kts` using `com.android.build.api.dsl.ApplicationExtension` + post-assemble APK copy task outputting `build/app/outputs/apk/<flavor>/<buildType>/${flavorName}_(${versionName})_[${appId}]_${versionCode}_${buildTypeName}.apk`
  - Generated `android/app/src/main/kotlin/<pkg>/WalleChannelHandler.kt` with pure-Kotlin APK Signing Block `0x71777777` reader
  - Patched `MainActivity.kt` registering `WalleChannelHandler` in `configureFlutterEngine`
  - Scaffolder flags `--test-channel-android`, `--test-id-android` (optional, with defaults) and full copy + executable bit preservation + surgical rebrand of `scripts/`

- [ ] **Step 1: Write failing scaffolder & Walle parser tests in `test/tool/walle_and_scaffold_test.dart`**

Create `test/tool/walle_and_scaffold_test.dart` verifying:
1. Running `dart run tool/create.dart <tmp>/demo_app --org com.acme --display-name "Acme App" --flavor acme --platforms android,ios --channel-android ACME01 --id-android 88` succeeds (exit 0).
2. Generated `config/dev.json`, `config/test.json`, `config/prod.json` exist with valid JSON and expected rebranded values.
3. Generated `scripts/build_and_notify_apk.sh` exists, has executable bit on POSIX, contains `FLAVOR="acme"`, `OBS_PROJECT="demo_app"`, `APP_DISPLAY_NAME="Acme App"`, and zero leftover `zephyr` in those fields; `.vscode/tasks.json` contains `--flavor acme` and `编译 Acme App `.
4. Generated `lib/core/platform/platform_adapter_io.dart` STILL preserves `'zephyr/walle'` and `lib/core/zephyr.dart` preserves `ZephyrCore` (Review Focus #5).
5. Generated `android/app/flavor.gradle.kts` uses `com.android.build.api.dsl.ApplicationExtension` (and does NOT reference `BaseAppModuleExtension` or `ApkVariantOutputImpl`), configures `buildFeatures { resValues = true }`, `lint`, `signingConfigs`, `productFlavors`, and custom APK output naming task.
6. Generated `WalleChannelHandler.kt` & `MainActivity.kt` exist under `android/app/src/main/kotlin/com/acme/demo_app/` with `package com.acme.demo_app`, channel `'zephyr/walle'`, and `0x71777777` Signing Block parser.
7. Generated project passes `flutter analyze` inside the temp dir.
8. Add a Kotlin JVM unit test inside the generated temp Android project (`WalleChannelReaderUnitTest.kt`) exercising the generated Walle parser against synthetic ZIP/APK byte buffers: (a) valid V2 Signing Block with `0x71777777` JSON, (b) valid V2 Signing Block WITH a non-zero ZIP EOCD comment, (c) plain ZIP without APK Signing Block, (d) `0x71777777` containing malformed JSON / `null` fields (Review Focus #2), executed via `./gradlew :app:testAcmeDebugUnitTest` before cleaning up the temp dir.

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/tool/walle_and_scaffold_test.dart`
Expected: FAIL (current `tool/create.dart` does not copy `scripts/`, generate `test.json`, use `ApplicationExtension`, or generate `WalleChannelHandler.kt`).

- [ ] **Step 3: Update `tool/create.dart`**

1. Copy `'scripts'` directory in `_copyDirectory`, add `'sh'`, `'ps1'`, `'py'`, `'env'`, `'csv'`, `'txt'` to `textExts`, and restore executable permissions (`chmod +x` on POSIX) for `.sh` and `.py` files.
2. Update `_writeEnvFiles` to also generate `config/test.json` (accepting optional `--test-channel-android` / `--test-id-android` flags).
3. Update `_rebrand` with surgical replacements for `.vscode/tasks.json`, `.vscode/launch.json`, `scripts/*`, and `distribute_options.yaml` without touching `zephyr/walle`, `ZephyrCore`, or `ZephyrApp`.
4. Upgrade `_configureAndroid`:
   - Write AGP 9.3.1 `flavor.gradle.kts` using `com.android.build.api.dsl.ApplicationExtension`, `buildFeatures { resValues = true }`, `lint { checkReleaseBuilds = false; abortOnError = false }`, `signingConfigs` (AGP default V2+V3 with explanatory comment for legacy `walle-cli`), `packaging`, `buildTypes`, `productFlavors`, and `androidComponents` / `afterEvaluate` `assemble` post-copy naming (`${flavorName}_(${versionName})_[${appId}]_${versionCode}_${buildTypeName}.apk` into `build/app/outputs/apk/<flavor>/<buildType>/`).
   - Locate `MainActivity.kt` under `android/app/src/main/kotlin/`, extract its `package`, write zero-dependency `WalleChannelHandler.kt` (exposing an internal `parseApkFile(file: File): Map<String, String>` helper using EOCD reverse scan supporting ZIP comments, `"APK Sig Block 42"` magic + size verification, `0x71777777` UTF-8 JSON extraction, safe exception handling), and patch `MainActivity.kt` to override `configureFlutterEngine` and register `WalleChannelHandler`.
5. Keep generated `test/core/app_config_test.dart` cleanly copied (and do NOT copy `test/tool/` or `test/scripts/` internal scaffolder tests unless appropriate — actually `tool/create.dart` doesn't copy `test/` at all, wait: let's make sure the generated project passes `flutter test` or copies `test/core/`! Let's check: currently `tool/create.dart` deletes `test/widget_test.dart` and does not copy `test/`. Running `flutter analyze` + `./gradlew :app:testAcmeDebugUnitTest` works cleanly without needing extra files in generated projects, OR copying `test/core/app_config_test.dart` gives generated projects a working unit test out of the box — let's check if copying `test/core/` makes `flutter test` pass cleanly in generated projects!).

- [ ] **Step 4: Run scaffolder & Android Gradle/Walle end-to-end verification**

Run: `flutter test test/tool/walle_and_scaffold_test.dart`
Expected: PASS (scaffolder generates project, rebrand verified, `flutter analyze` passes, Android Gradle AGP 9.3.1 compiles `flavor.gradle.kts` + `WalleChannelHandler.kt` + `MainActivity.kt`, and Kotlin unit tests for Walle Signing Block parsing pass on all 4 edge cases!).

- [ ] **Step 5: Commit Task 3**

```bash
git add tool/create.dart test/tool/walle_and_scaffold_test.dart
git commit -m "feat(scaffold): migrate Android flavor DSL to AGP 9 and inject pure-Kotlin Walle reader"
```

---

### Task 4: Documentation & Agent Coding Standards Sync + Full Verification

**Files:**
- Modify: `README.md`
- Modify: `README_CN.md`
- Modify: `.agent/skills/coding_standards/rules/data_and_utilities.md`

**Interfaces:**
- Consumes: Finalized APIs and file structure from Tasks 1–3.
- Produces: Up-to-date English & Chinese docs and agent coding rules reflecting Walle runtime config override, `config/{dev,test,prod}.json`, multi-packaging VS Code tasks, and `scripts/` upload/notify setup.

- [ ] **Step 1: Update `README.md`, `README_CN.md`, and `.agent/skills/coding_standards/rules/data_and_utilities.md`**

Document:
- `AppConfig` runtime Walle override priority (`Walle APK Signing Block > compile-time config/*.json`), `AppConfig.activeBaseUrl` / `activeChannel` / `activeAppId` / `walleUid`, and `zephyr.config` shortcuts.
- Multi-env `config/{dev,test,prod}.json`, VS Code build tasks, and `scripts/` OBS upload + DingTalk notification setup (`obs_config.example.env` -> `.obs.env`, `notify_config.example.env` -> `.notify.env`).

- [ ] **Step 2: Run full project verification suite**

Run:
1. `flutter analyze`
2. `flutter test`
3. `bash -n scripts/build_and_notify_apk.sh`
4. `python3 -m py_compile scripts/obs_apk_upload.py scripts/verify_config.py`
5. `python3 -m unittest -v test/scripts/test_packaging_scripts.py`

Expected: Every command exits 0 with zero errors or warnings.

- [ ] **Step 3: Commit Task 4**

```bash
git add README.md README_CN.md .agent/skills/coding_standards/rules/data_and_utilities.md
git commit -m "docs: document Walle config overrides, multi-env packaging, and upload scripts"
```
