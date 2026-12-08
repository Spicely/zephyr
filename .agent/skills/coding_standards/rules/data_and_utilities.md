# 2. Core & Services (`lib/core`)

Access core services via `zephyr` (`lib/core/zephyr.dart`):
- `zephyr.logger` — structured logging (avoid `print`).
- `zephyr.db` — Drift `AppDatabase` & `AppPrefs`.
- `zephyr.config` — runtime paths, `appName`, `sdkConfig`, and active config delegates (`baseUrl`, `channel`, `appId`, `uid`).
- `zephyr.tools` — `exceptionCapture`, `getCacheSize`, `downloadTo`, `downloadAndSaveFile`, `phoneInputFormatter`, `isEmpty`.
- `zephyr.apis` — connection-pooled `ApiClient` (`client.request<T>`).
- `zephyr.upgrade` — `isRemoteNewer`, atomic package download, and store redirect.
- `AppConfig` (`lib/core/config/app_config.dart`) — compile-time `--dart-define-from-file=config/{dev,test,prod}.json` constants with Android Walle APK Signing Block (`0x71777777` via `MethodChannel('zephyr/walle')`) runtime overrides (`activeBaseUrl`, `activeChannel`, `activeAppId`, `walleUid`). Always initialized in `zephyr.init()` before `apis.init()`.

### Mixins (`lib/core/mixins/`)
- **`NavigationMixin`**: Define explicit named navigation methods (`goHome`, `toBrowser`, `toSettings`) wrapping `AppRouter.router`; never scatter `AppRouter.router` calls inside Pages, Controllers, or Dialogs.
- **`PermissionMixin`**: Platform-aware permission checks with compliance banner prompts.
- **`FocusMixin`**: Safe keyboard focus dismissal.
