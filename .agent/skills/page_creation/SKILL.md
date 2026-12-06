---
name: Page Creation (Riverpod + GoRouter)
description: 在 Zephyr 中使用 Riverpod 3.x 与 GoRouter 创建新页面的标准四步流程。
---

# 页面创建规范（Riverpod 3.x + GoRouter）

新建功能模块（例如 `settings`）统一位于 `lib/features/settings/`（扁平双文件，无冗余子目录）：
- `lib/features/settings/settings_controller.dart` — 不可变 `State` + `Notifier<SettingsState>` + `NotifierProvider.autoDispose`
- `lib/features/settings/settings_page.dart` — `ConsumerWidget` / `ConsumerStatefulWidget`，顶层路由页面包裹 `PageShell`

## 标准四步流程

1. **声明路由路径**（`lib/router/app_router.dart`）：在 `Routes` 中新增 `static const settings = '/settings';`。
2. **注册 `GoRoute`**（`lib/router/app_router.dart`）：在 `AppRouter.router.routes` 中添加路由映射，外部参数通过 `state.uri.queryParameters` 或 `state.extra` 显式传入构造函数。
3. **封装具名跳转**（`lib/core/mixins/navigation_mixin.dart`）：添加 `void toSettings()`，禁止在 UI 层直接调用 `AppRouter.router`。
4. **实现 Controller 与 Page**：
   - 带参控制器使用 Dart 3 Record + `NotifierProvider.autoDispose.family`（参考 `BrowserController`）。
   - 异步回调后必须校验 `if (!ref.mounted) return;` 再更新 `state`；控制器资源通过 `ref.onDispose` 释放。
