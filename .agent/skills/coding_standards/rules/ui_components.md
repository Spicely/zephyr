# 1. UI Widgets (`lib/widgets/<category>/`)

All reusable UI components MUST be grouped into semantic category directories under `lib/widgets/` (never place standalone single-file widgets directly in `lib/widgets/` root, as multiple sibling variants belong together by category):

- **`buttons/`** — Button variants:
  - `primary_button.dart` (`PrimaryButton`): Gradient primary button with built-in `TapDebouncer`.
  - `async_button.dart` (`AsyncButton`): Async button with loading spinner and `zephyr.tools.exceptionCapture`.
- **`dialogs/`** — Modal dialogs & sheets invoked via `SmartDialog.show` (route internal links via `NavigationMixin`, resolve action labels via `S.of(context)`):
  - `confirm_dialog.dart` (`ConfirmDialog`): Reusable Cupertino confirmation dialog via `ConfirmDialog.show(...)`.
  - `permission_dialog.dart` (`PermissionDialog`)
  - `privacy_dialog.dart` (`PrivacyDialog`)
  - `upgrade_dialog.dart` (`UpgradeDialog`): Lightweight native HTML/link parser without `flutter_html`.
- **`feedback/`** — Loading, empty, pull-to-refresh & state containers:
  - `async_view.dart` (`AsyncView<T>`): Future state builder with retryable error view and `AsyncViewController.reload()`.
  - `empty_view.dart` (`EmptyView`): Empty-state overlay defaulting to `S.of(context).noData`.
  - `refresh_view.dart` (`RefreshView`): Unified pull-to-refresh, load-more, `initData` skeleton, and `EmptyView` wrapper.
  - `widget_theme.dart` (`WidgetTheme` / `widgetTheme`): Shared loading/error widget builder configuration.
- **`forms/`** — Form inputs & verification helpers:
  - `countdown_text.dart` (`CountdownText`): Verification code countdown driven by `CountdownController` and `S.of(context)`.
- **`layout/`** — Page shells, structural containers & dividers:
  - `page_shell.dart` (`PageShell`): Root route wrapper handling double-back exit, Android `isBackToDesktop`, and tap-outside unfocus.
  - `keep_alive_box.dart` (`KeepAliveBox`): `AutomaticKeepAliveClientMixin` wrapper for `PageView` / `TabBarView` tabs.
  - `grid_box.dart` (`GridBox` & `GridItem`): Non-scrolling grid layout and tile.
  - `section_divider.dart` (`SectionDivider`): Centered text flanked by `Divider`s.
  - `aurora_backdrop.dart` (`AuroraBackdrop`): Multi-stop gradient backdrop container.
- **`media/`** — Images, avatars & graphic renderers:
  - `cached_image.dart` (`CachedImage`): DPR-aware network/asset/file/memory image widget with `Shimmer` placeholder and rounded corners.
- **`tiles/`** — List rows & interactive cells:
  - `setting_tile.dart` (`SettingTile`): Configurable row (`title`, `value`, `leading`, `showArrow`, `showDivider`, `onTap`).
