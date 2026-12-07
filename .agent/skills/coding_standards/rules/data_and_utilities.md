# 2. Core & Services (`lib/core`)

Access core services via `zephyr` (`lib/core/zephyr.dart`):
- `zephyr.logger` — structured logging (avoid `print`).
- `zephyr.db` — Drift `AppDatabase` & `AppPrefs`.
- `zephyr.config` — runtime paths, `appName`, `sdkConfig`.
- `zephyr.tools` — `exceptionCapture`, `getCacheSize`, `downloadTo`, `downloadAndSaveFile`, `phoneInputFormatter`, `isEmpty`.
- `zephyr.apis` — connection-pooled `ApiClient` (`client.request<T>`).
- `zephyr.upgrade` — `isRemoteNewer`, atomic package download, and store redirect.
- `AppConfig` (`lib/core/config/app_config.dart`) — compile-time `--dart-define-from-file=config/*.json` constants.

### Mixins (`lib/core/mixins/`)
- **`NavigationMixin`**: Define explicit named navigation methods (`goHome`, `toBrowser`, `toSettings`) wrapping `AppRouter.router`; never scatter `AppRouter.router` calls inside Pages, Controllers, or Dialogs.
- **`PermissionMixin`**: Platform-aware permission checks with compliance banner prompts.
- **`FocusMixin`**: Safe keyboard focus dismissal.
