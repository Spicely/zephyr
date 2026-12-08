# Zephyr

极简、**零 Mason 依赖**的生产级 Flutter 母版工程与脚手架，基于 **Riverpod 3 + GoRouter + Drift + Dio** 构建。

## 核心特性

- **母版即工程（告别双目录同步）**：仓库本身就是一个可直接打开调试、`flutter run` 与 `flutter analyze` 的标准 Flutter 项目，彻底淘汰 `__brick__` Mustache 占位符破坏语法分析的痛点。
- **单文件按需脚手架（零多余文件）**：内置纯 Dart 脚本 `tool/create.dart`，无需安装 Mason CLI；仅生成你指定的目标平台目录（如仅 `android,ios`），自动清理默认计数器测试，且不会把脚手架脚本或未选插件带入新项目。
- **标准 ARB 多语言体系**：多语言词条统一维护在 `lib/l10n/intl_*.arb`，通过 `dart run tool/generate_l10n.dart` 生成 `S.of(context)` / `S.current` 并由 `globalControllerProvider` 驱动 `MaterialApp` 语言切换。
- **可插拔单文件支付模块**：支付宝（`alipay`）、微信支付（`wechat`）、苹果/谷歌内购（`iap`）收敛于 `tool/templates/payments/`，创建新项目时按需注入 `lib/core/payments/` 并自动挂载对应依赖。
- **原生 JSON 多环境配置 + Android Walle 运行时覆写**：基于 `--dart-define-from-file=config/{dev,test,prod}.json` 驱动多环境编译；Android 宿主内置零依赖纯 Kotlin Walle 签名块（`0x71777777`）解析器，通过 `MethodChannel('zephyr/walle')` 在启动时读取服务端二次打渠道包写入的 `domain` / `channel` / `projectId` / `uid`，非空时自动覆写本地配置，非 Android 或异常静默回退本地默认值。
- **多打包方式与去敏上传通知模板**：提供 AGP 9.3.1 原生 `flavor.gradle.kts` 自定义 APK 命名、8 条 VS Code 多打包任务，以及通用跨平台 `scripts/` 模板（正式服 `BASE_URL` 校验、华为云 OBS 上传与可选钉钉群通知）。

## 快速使用

```bash
# 1. 直接运行或维护母版工程
flutter pub get
flutter run --dart-define-from-file=config/dev.json

# 2. 修改 lib/l10n/*.arb 后重新生成多语言代码
dart run tool/generate_l10n.dart

# 3. 交互式生成新项目（无需安装 Mason）
dart run tool/create.dart

# 4. 命令行一键生成新项目（按需指定平台与支付模块：alipay,wechat,iap）
dart run tool/create.dart ../my_app \
  --org com.acme \
  --display-name "Acme Studio" \
  --flavor acme \
  --platforms android,ios \
  --payments alipay,wechat
```

## 目录结构

```text
lib/
├── core/         # 核心底座：AppConfig、连接池 ApiClient、Drift 数据库、Toolkit、ThemeTokens、Mixins
├── l10n/         # 官方 ARB 多语言词条配置（intl_zh.arb、intl_en.arb）
├── generated/    # 自动生成的 S 多语言代理与消息表
├── widgets/      # 分类化组件库：buttons/、dialogs/、feedback/、forms/、layout/、media/、tiles/
├── features/     # 按业务特性聚合页面：splash、home、browser（无空壳 bindings 层）
├── router/       # GoRouter 路由表与常量（app_router.dart）
└── main.dart     # 应用启动入口
config/           # dev.json / test.json / prod.json 原生编译环境参数
scripts/          # 通用打包校验、华为云 OBS 上传与可选钉钉通知脚本模板
tool/
├── create.dart       # 纯 Dart 项目生成脚手架（不会拷贝进新项目）
├── generate_icons.dart
├── generate_l10n.dart
└── templates/        # 可插拔支付服务单文件模板与默认签名证书
```

## 运行时配置与发版脚本

- **配置生效优先级**：`AppConfig` 提供 `activeBaseUrl` / `activeChannel` / `activeAppId` / `walleUid`（同步代理至 `zephyr.config.baseUrl` / `channel` / `appId` / `uid`），优先级为 **Android Walle APK 签名块覆写 > 显式 `--dart-define=CHANNEL/ID` > `config/{dev,test,prod}.json` 本地配置**。
- **OBS 上传与钉钉通知**：复制 `scripts/obs_config.example.env` 为 `scripts/.obs.env`（如需钉钉群通知，再复制 `scripts/notify_config.example.env` 为 `scripts/.notify.env`），随后执行 `./scripts/build_and_notify_apk.sh --env prod` 或在 VS Code Tasks 中一键触发。敏感配置已加入 `.gitignore`。
