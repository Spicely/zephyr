# 1. UI Widgets (`lib/widgets`)

Always reuse components from `lib/widgets/` over raw boilerplate:

- **`CachedImage`** (`lib/widgets/cached_image.dart`): DPR-aware network/asset/file/memory image widget with `Shimmer` placeholder and rounded corners.
- **`PrimaryButton`** (`lib/widgets/primary_button.dart`): Gradient primary button with built-in `TapDebouncer`.
- **`AsyncButton`** (`lib/widgets/async_button.dart`): Async button with loading spinner and `zephyr.tools.exceptionCapture`.
- **`RefreshView`** (`lib/widgets/refresh_view.dart`): Unified pull-to-refresh, load-more, `initData` skeleton, and `EmptyView` wrapper.
- **`SettingTile`** (`lib/widgets/setting_tile.dart`): Configurable row (`title`, `value`, `leading`, `showArrow`, `showDivider`, `onTap`).
- **`GridBox` & `GridItem`** (`lib/widgets/grid_box.dart`): Non-scrolling grid layout and tile.
- **`AsyncView<T>`** (`lib/widgets/async_view.dart`): Future state builder with retryable error view and `AsyncViewController.reload()`.
- **`KeepAliveBox`** (`lib/widgets/keep_alive_box.dart`): `AutomaticKeepAliveClientMixin` wrapper for `PageView` / `TabBarView` tabs.
- **`EmptyView`** (`lib/widgets/empty_view.dart`): Empty-state overlay.
- **`SectionDivider`** (`lib/widgets/section_divider.dart`): Centered text flanked by `Divider`s.
- **`PageShell`** (`lib/widgets/page_shell.dart`): Root route wrapper handling double-back exit, Android `isBackToDesktop`, and tap-outside unfocus.
- **`CountdownText`** (`lib/widgets/countdown_text.dart`): Verification code countdown driven by `CountdownController`.
- **Dialogs** (`lib/widgets/dialogs/`): Place custom dialogs (`PermissionDialog`, `PrivacyDialog`, `UpgradeDialog`) in `lib/widgets/dialogs/` and invoke via `SmartDialog.show`.
