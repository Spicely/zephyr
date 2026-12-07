---
name: Coding Standards
description: Zephyr project coding standards covering categorized UI widgets (`lib/widgets/<category>/`), unified ARB localization (`lib/l10n/`), and core infrastructure (`lib/core/`).
---

# Zephyr Coding Standards

Always read the relevant rule file before modifying UI or data layers:

1. **[UI Widgets](rules/ui_components.md)** — Categorized component directories under `lib/widgets/`: `buttons/` (`PrimaryButton`, `AsyncButton`), `dialogs/` (`ConfirmDialog`, `PermissionDialog`, `PrivacyDialog`, `UpgradeDialog`), `feedback/` (`AsyncView`, `EmptyView`, `RefreshView`, `WidgetTheme`), `forms/` (`CountdownText`), `layout/` (`AuroraBackdrop`, `GridBox`, `KeepAliveBox`, `PageShell`, `SectionDivider`), `media/` (`CachedImage`), and `tiles/` (`SettingTile`).
2. **[Core & Services](rules/data_and_utilities.md)** — `zephyr` hub (`lib/core/zephyr.dart`), `AppConfig`, Drift `AppDatabase`, `NavigationMixin`, `PermissionMixin`.
3. **[General Guidelines](rules/general_guidelines.md)** — Riverpod 3 `Notifier` conventions, `flutter_intl` ARB localization (`lib/l10n/` + `S.of(context)`), `material_ui` / `cupertino_ui` imports, and `ThemeTokens`.
4. **[UI/UX & Interaction Design](rules/ui_ux_design.md)** — Smooth transitions, tactile bounce feedback, and depth.
5. **[Documentation Style](rules/file_headers.md)** — Concise high-signal doc comments without ASCII banners.
