# Zephyr

极简、**零 Mason 依赖**的生产级 Flutter 母版工程与脚手架，基于 **Riverpod 3 + GoRouter + Drift + Dio** 构建。

## 核心特性

- **母版即工程（告别双目录同步）**：仓库本身就是一个可直接打开调试、`flutter run` 与 `flutter analyze` 的标准 Flutter 项目，彻底淘汰 `__brick__` Mustache 占位符破坏语法分析的痛点。
- **单文件按需脚手架（零多余文件）**：内置纯 Dart 脚本 `tool/create.dart`，无需安装 Mason CLI；仅生成你指定的目标平台目录（如仅 `android,ios`），自动清理默认计数器测试，且不会把脚手架脚本或未选插件带入新项目。
- **标准 ARB 多语言体系**：多语言词条统一维护在 `lib/l10n/intl_*.arb`，通过 `dart run tool/generate_l10n.dart` 生成 `S.of(context)` / `S.current` 并由 `globalControllerProvider` 驱动 `MaterialApp` 语言切换。
- **可插拔单文件支付模块**：支付宝（`alipay`）、微信支付（`wechat`）、苹果/谷歌内购（`iap`）收敛于 `tool/templates/payments/`，创建新项目时按需注入 `lib/core/payments/` 并自动挂载对应依赖。
- **原生 JSON 编译环境配置**：基于 `--dart-define-from-file=config/dev.json` 与 `config/prod.json` 驱动多环境、多渠道号与 AppId，无需反复生成代码。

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
config/           # dev.json / prod.json 原生编译环境参数
tool/
├── create.dart       # 纯 Dart 项目生成脚手架（不会拷贝进新项目）
├── generate_icons.dart
├── generate_l10n.dart
└── templates/        # 可插拔支付服务单文件模板与默认签名证书
```
