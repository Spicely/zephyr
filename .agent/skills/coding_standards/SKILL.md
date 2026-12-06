---
name: Coding Standards
description: Zephyr project coding standards covering reusable UI widgets (`lib/widgets`) and core infrastructure (`lib/core`).
---

# Zephyr Coding Standards

Always read the relevant rule file before modifying UI or data layers:

1. **[UI Widgets](rules/ui_components.md)** — `CachedImage`, `PrimaryButton`, `AsyncButton`, `RefreshView`, `AsyncView`, `SettingTile`, `GridBox`, `PageShell`, `CountdownText`, `EmptyView`, `SectionDivider`, and `dialogs/`.
2. **[Core & Services](rules/data_and_utilities.md)** — `zephyr` hub (`lib/core/zephyr.dart`), `AppConfig`, Drift `AppDatabase`, `NavigationMixin`, `PermissionMixin`.
3. **[General Guidelines](rules/general_guidelines.md)** — Riverpod 3 `Notifier` conventions and `ThemeTokens`.
4. **[UI/UX & Interaction Design](rules/ui_ux_design.md)** — Smooth transitions, tactile bounce feedback, and depth.
5. **[Documentation Style](rules/file_headers.md)** — Concise high-signal doc comments.
