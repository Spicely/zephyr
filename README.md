# Zephyr

[中文文档](README_CN.md)

A lightweight, **Zero-Mason** Flutter starter & project scaffolder built with **Riverpod 3**, **GoRouter**, **Drift**, and **Dio**.

## Why Zephyr?

- **Directly Runnable Mother-Project**: The repository root is a valid, runnable Flutter app (`flutter analyze` and `flutter run` work immediately with zero `{{mustache}}` template sync steps).
- **Zero-Mason Single-File Scaffolder**: `dart run tool/create.dart` spins up a new rebranded project in seconds, creating **only** the target platforms and optional payment modules you choose — leaving zero generator scripts or unused plugins behind.
- **Native JSON Environment Profiles**: Uses Flutter's `--dart-define-from-file=config/dev.json` (`prod.json`) for zero-codegen multi-channel builds.

## Quick Start

```bash
# Run or develop the template directly
flutter pub get
flutter run --dart-define-from-file=config/dev.json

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
├── widgets/      # Flat reusable UI kit (CachedImage, PrimaryButton, RefreshView, AsyncView, PageShell...)
├── features/     # Feature-first modules (splash, home, browser)
├── router/       # GoRouter configuration & route constants
└── main.dart
tool/
├── create.dart       # Zero-dependency project scaffolder (not copied into new apps)
├── generate_icons.dart
└── templates/        # Optional plug-and-play payment modules & fallback keystore
```
