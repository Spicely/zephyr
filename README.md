# Zephyr

[中文文档](README_CN.md)

A lightweight, **Zero-Mason** Flutter starter & project scaffolder built with **Riverpod 3**, **GoRouter**, **Drift**, and **Dio**.

## Why Zephyr?

- **Directly Runnable Mother-Project**: The repository root is a valid, runnable Flutter app (`flutter analyze` and `flutter run` work immediately with zero `{{mustache}}` template sync steps).
- **Zero-Mason Single-File Scaffolder**: `dart run tool/create.dart` spins up a new rebranded project in seconds, creating **only** the target platforms and optional payment modules you choose — leaving zero generator scripts or unused plugins behind.
- **Unified ARB Localization**: Multi-language strings live in `lib/l10n/intl_*.arb` (`dart run tool/generate_l10n.dart`) and flow through `S.of(context)` / `S.current` + `globalControllerProvider`.
- **Native JSON Environment Profiles & Android Walle Overrides**: Uses `--dart-define-from-file=config/{dev,test,prod}.json` for zero-codegen multi-environment builds, while Android hosts automatically read zero-dependency Walle APK Signing Block (`0x71777777`) overrides (`domain`, `channel`, `projectId`, `uid`) via `MethodChannel('zephyr/walle')` at startup with safe local fallbacks.
- **Multi-Mode Packaging & Generic OBS/DingTalk Release Scripts**: Ships AGP 9.3.1 `flavor.gradle.kts` custom APK naming, multi-environment VS Code build tasks, and sanitized cross-platform `scripts/` templates for prod `BASE_URL` verification, Huawei Cloud OBS upload, and optional DingTalk notifications.

## Quick Start

```bash
# Run or develop the template directly
flutter pub get
flutter run --dart-define-from-file=config/dev.json

# Regenerate l10n code after editing lib/l10n/*.arb
dart run tool/generate_l10n.dart

# Scaffold a new project interactively (no Mason required)
dart run tool/create.dart

# Or scaffold in one command with optional payment modules (alipay / wechat / iap)
dart run tool/create.dart ../my_app \
  --org com.acme \
  --display-name "Acme Studio" \
  --flavor acme \
  --platforms android,ios \
  --payments alipay,wechat
```

## Directory Layout

```text
lib/
├── core/         # AppConfig, pooled ApiClient, Drift AppDatabase, Toolkit, ThemeTokens, Mixins
├── l10n/         # Official ARB localization catalogs (intl_zh.arb, intl_en.arb)
├── generated/    # Generated S localization delegate & lookups
├── widgets/      # Categorized UI kit (buttons/, dialogs/, feedback/, forms/, layout/, media/, tiles/)
├── features/     # Feature-first modules (splash, home, browser)
├── router/       # GoRouter configuration & route constants
└── main.dart
config/           # dev.json / test.json / prod.json compile-time profiles
scripts/          # Generic APK build, prod BASE_URL verify, OBS upload & optional DingTalk notify templates
tool/
├── create.dart       # Zero-dependency project scaffolder (not copied into new apps)
├── generate_icons.dart
├── generate_l10n.dart
└── templates/        # Optional plug-in payment modules & fallback keystore
```

## Runtime Config & Release Scripts

- **Config Priority**: `AppConfig` resolves `activeBaseUrl`, `activeChannel`, `activeAppId`, and `walleUid` (also exposed via `zephyr.config.baseUrl` / `channel` / `appId` / `uid`) with precedence **Android Walle APK Signing Block > explicit `--dart-define=CHANNEL/ID` > `config/{dev,test,prod}.json`**.
- **OBS Upload & Notifications**: Copy `scripts/obs_config.example.env` to `scripts/.obs.env` (and optionally `scripts/notify_config.example.env` to `scripts/.notify.env`), then run `./scripts/build_and_notify_apk.sh --env prod` (or use VS Code Tasks). Local `.obs.env`, `.notify.env`, and `obs_credentials.csv` are gitignored.
