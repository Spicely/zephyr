# Zephyr Android Walle 配置覆写与多打包体系设计文档

- **日期**：2026-12-08
- **状态**：待评审
- **适用范围**：`zephyr` 母版工程、纯 Dart 脚手架 `tool/create.dart` 及所有由其生成的派生 Flutter 项目

---

## 1. 背景与目标（Why & Goals）

### 1.1 背景
当前 `zephyr` 的 [app_config.dart](../../../lib/core/config/app_config.dart) 仅包含编译期 `String.fromEnvironment(...)` 静态常量，[api_service.dart](../../../lib/core/network/api_service.dart) 直接读取静态常量；同时在从 Mason 重构为零 Mason 母版的过程中，Android 自定义 APK 命名、`buildFeatures.resValues`、`lint` 配置、多环境打包任务（`.vscode/tasks.json`）以及打包后上传 OBS + 钉钉通知的脚本模板均被精简或缺失。

实际发版流程中，Android 需要支持服务端通过 **美团 Walle（APK V2 签名块）** 对母包进行二次打渠道包写入配置（`domain`、`channel`、`projectId`、`uid`），客户端启动时优先读取 Walle 写入值并在空值时回退到本地编译配置；同时开发与测试日常需要多环境打包方式以及一键编译、上传 OBS 与发送通知的通用脚本。

### 1.2 目标（Goals）
1. **Android Walle 运行时覆写本地配置**：在应用启动阶段读取 Android APK V2 签名块中的 `domain`、`channel`、`projectId`、`uid`，非空（且 `domain` 合法）时覆盖本地编译期配置，空值或非 Android 平台自动回退本地配置。
2. **轻量级原生 Walle 注入**：由 `tool/create.dart` 在创建 Android 宿主时自动注入零外部依赖的纯 Kotlin `WalleChannelHandler.kt`（直接解析 APK Signing Block `0x71777777` JSON 载荷，100% 兼容美团 Walle 协议），不依赖已下线的 JCenter 仓库，也不引入任何重型业务 SDK（如友盟、华为 Ads、支付宝等）。
3. **补齐 AGP 9.x 原生 Android Gradle 打包配置**：在 `android/app/flavor.gradle.kts` 采用 AGP 9 标准 `ApplicationExtension`，补全 `buildFeatures { resValues = true }`、`lint`、现代签名配置以及 `assemble` 后置自定义 APK 命名任务。
4. **多环境配置与多打包方式**：新增 `config/test.json`，与 `config/dev.json`、`config/prod.json`、`distribute_options.yaml`、`.vscode/launch.json`、`.vscode/tasks.json` 对齐。
5. **通用化上传与通知脚本模板**：在 `scripts/` 下提供完全去敏、参数化的跨平台（Shell + PowerShell + Python）APK 打包、正式服配置校验、华为云 OBS 上传、钉钉群通知模板，并由 `tool/create.dart` 随项目一起生成与自动 rebrand。

### 1.3 非目标（Non-Goals）
- 不实现基于后端 HTTP 配置接口的运行时热覆盖（仅支持 Android Walle APK 写入覆写本地配置）。
- 不引入或移植 `ttcd` 的 `device_infos` 全量插件（OAID/IMEI/IDFA/支付宝小程序跳转等业务能力不在母版职责内）。
- 不在仓库中提交任何真实 AK/SK、钉钉 Webhook Token、真实手机号或业务私有域名/桶名。

### 1.4 反目标（Anti-Goals）
- 不能破坏 Web / iOS / macOS / Windows 的编译和运行（Web 端不得引入 `dart:io` 或未保护的平台通道调用）。
- Walle 读取失败、未打入 Walle 签名块或写入非法 URL 时，绝不能导致应用崩溃、启动卡死或 `Dio` `baseUrl` 损坏。
- `tool/create.dart` 的字符串替换（rebrand）不能误伤 `ZephyrCore`、`zephyr/walle` 通道名或合法 Dart 标识符。

---

## 2. 约束条件（Constraints）

- `zephyr` 本身是零 Mason 母版工程，仓库根目录不含 `android/` 和 `ios/` 目录；Android 宿主由 `tool/create.dart` 执行 `flutter create` 后动态配置生成。
- 必须保持跨平台兼容（Android / iOS / Web / macOS / Windows），所有 `dart:io` / 原生桥接代码必须收口在 `lib/core/platform/` 条件导入层。
- 必须遵守项目既有规范（Riverpod 3、无 `print`、统一通过 `zephyr` 访问核心服务）。
- Gradle 脚本需原生适配 Flutter 3.50+ 默认生成的 **AGP 9.3.1 + Gradle 9.5.0（`android.newDsl=true`）**：采用 `com.android.build.api.dsl.ApplicationExtension`，不依赖已移除的 `BaseAppModuleExtension`、`applicationVariants` / `ApkVariantOutputImpl` 及已下线的 `jcenter()`。

---

## 3. 备选方案对比（Approaches）

| 维度 | 方案 1：独立轻量通道 `zephyr/walle` + 统一配置层（**已选定**） | 方案 2：复用 `com.muka.device_infos` 通道协议 |
|---|---|---|
| 原生通道名 | `zephyr/walle` | `com.muka.device_infos` |
| 方法设计 | 单次 `getChannelInfo` 返回 `{channel, projectId, domain, uid}` Map | 拆分 `getDomain`、`projectId`、`getChannelInfo(type)` 多次调用 |
| 启动 IPC 次数 | Android 仅 1 次，非 Android 0 次 | 至少 3~4 次 |
| 后续插件兼容性 | 零冲突：即使派生项目后续引入老 `device_infos` 插件也互不干扰 | 若后续引入 `device_infos` 插件会发生同名 `MethodChannel` 覆盖冲突 |
| 维护成本 | 极低，职责单一 | 需持续对齐外部插件历史协议 |

**选定结论**：采用 **方案 1**，单次 IPC、零通道冲突、轻量干净，最契合 `zephyr` 母版架构。

---

## 4. 详细设计

### 4.1 Dart 配置与平台适配层

#### 4.1.1 平台适配层（`lib/core/platform/`）
- 在 `lib/core/platform/platform_adapter_stub.dart` 新增：
  ```dart
  Future<Map<String, String>> readWalleChannelInfo() async => const <String, String>{};
  ```
- 在 `lib/core/platform/platform_adapter_io.dart` 新增：
  ```dart
  const MethodChannel _walleChannel = MethodChannel('zephyr/walle');

  Future<Map<String, String>> readWalleChannelInfo() async {
    if (!Platform.isAndroid) return const <String, String>{};
    try {
      final raw = await _walleChannel.invokeMapMethod<Object?, Object?>('getChannelInfo');
      if (raw == null || raw.isEmpty) return const <String, String>{};
      return <String, String>{
        for (final entry in raw.entries)
          if (entry.key is String && entry.value != null)
            entry.key as String: entry.value.toString().trim(),
      };
    } catch (_) {
      return const <String, String>{};
    }
  }
  ```
- 说明：仅在 Android 平台调用原生通道；在单元测试、桌面端、iOS、Web 以及尚未注册原生 Handler 的宿主中均安全返回空 Map，绝不抛出未捕获异常。

#### 4.1.2 `AppConfig`（`lib/core/config/app_config.dart`）
保留所有现有编译期常量以保证 100% 向下兼容，同时增加可选单平台覆写常量（兼容 `--dart-define=CHANNEL=... --dart-define=ID=...`）与运行时 Walle 覆写层：

- **编译期常量（本地兜底）**：
  - `env = String.fromEnvironment('APP_ENV')`
  - `flavor = String.fromEnvironment('FLAVOR')`
  - `appName = String.fromEnvironment('APP_NAME', defaultValue: 'Zephyr')`
  - `baseUrl = String.fromEnvironment('BASE_URL', defaultValue: 'https://api.example.com')`
  - `baseUrlDev = String.fromEnvironment('BASE_URL_DEV', defaultValue: 'https://dev-api.example.com')`
  - `channel = String.fromEnvironment('CHANNEL')`（可选显式覆盖）
  - `channelAndroid = String.fromEnvironment('CHANNEL_ANDROID', defaultValue: 'DLXJJL001')`
  - `channelIos = String.fromEnvironment('CHANNEL_IOS', defaultValue: 'DNXJ2IOS')`
  - `appId = String.fromEnvironment('ID')`（可选显式覆盖）
  - `appIdAndroid = String.fromEnvironment('APP_ID_ANDROID', defaultValue: '45')`
  - `appIdIos = String.fromEnvironment('APP_ID_IOS', defaultValue: '46')`
- **运行时 Walle 覆写状态与初始化**：
  - `static Future<void> init({Future<Map<String, String>> Function()? loader}) async`：幂等初始化（二次调用直接返回），默认调用 `readWalleChannelInfo()`。
  - 清洗与校验规则：
    - 所有字段 `.trim()`。
    - `domain` 校验：`Uri.tryParse(raw)` 必须为 `http` 或 `https` 且 `host.isNotEmpty`，否则忽略该非法值并回退本地 `localBaseUrl`（同时通过回调或 `debugPrint` 记录警告，避免 `AppConfig` 反向依赖 `zephyr` 造成循环依赖）。
    - `channel`、`projectId`、`uid` 非空即生效。
  - `@visibleForTesting static void resetForTest()`：用于单元测试重置静态状态。
- **对外生效只读属性（优先级：Walle > 本地编译配置）**：
  - `isProd`：`env == 'prod' || (env.isEmpty && kReleaseMode)`
  - `localBaseUrl`：`env.isNotEmpty ? baseUrl : (isProd ? baseUrl : baseUrlDev)`
  - `activeBaseUrl`：`_walleDomain.isNotEmpty ? _walleDomain : localBaseUrl`
  - `localChannel`：`channel.isNotEmpty ? channel : (isIos ? channelIos : channelAndroid)`
  - `activeChannel`：`_walleChannel.isNotEmpty ? _walleChannel : localChannel`
  - `localAppId`：`appId.isNotEmpty ? appId : (isIos ? appIdIos : appIdAndroid)`
  - `activeAppId`：`_walleProjectId.isNotEmpty ? _walleProjectId : localAppId`
  - `activeProjectId`：`activeAppId`（语义别名）
  - `walleUid`：`_walleUid`（无值时为 `''`）
  - `hasWalleOverride`：任一 Walle 字段非空时为 `true`

#### 4.1.3 启动顺序与网络层接入（`lib/core/zephyr.dart` & `lib/core/network/api_service.dart`）
- `ZephyrCore.init()` 中将 `AppConfig.init()` 纳入首个 `Future.wait([...])`，**严格保证在 `apis.init()` 之前完成**：
  ```dart
  await Future.wait([AppConfig.init(), config.init(), tools.init(), db.init(), S.load(initLocale)]);
  apis.init();
  ```
- `RuntimeConfig`（`zephyr.config`）补充只读代理属性（不复制状态）：
  - `String get baseUrl => AppConfig.activeBaseUrl;`
  - `String get channel => AppConfig.activeChannel;`
  - `String get appId => AppConfig.activeAppId;`
  - `String get uid => AppConfig.walleUid;`
- `ApiService.init()` 改为统一读取 `AppConfig`：
  ```dart
  client.baseUrl = AppConfig.activeBaseUrl;
  client.headerBuilder = () async => {
    'channel': AppConfig.activeChannel,
    'appId': AppConfig.activeAppId,
  };
  ```

---

### 4.2 Android Gradle 与原生 Walle 注入（`tool/create.dart`）

在 `tool/create.dart` 的 `_configureAndroid(...)` 中完成以下增强：

1. **升级并补齐 `android/app/flavor.gradle.kts`（原生适配 AGP 9.3.1 `ApplicationExtension`）**：
   - 使用 `configure<com.android.build.api.dsl.ApplicationExtension>`：
     - `buildFeatures { resValues = true }`
     - `lint { checkReleaseBuilds = false; abortOnError = false }`
     - `signingConfigs`：创建 `release` 与 `$flavor`（密码/别名支持环境变量覆盖，默认 `123456` / `$flavor`）；**按 AGP 最新默认签名方案保持 V2 + V3 开启**（并附注释说明如需兼容老版 `walle-cli` 可显式关闭 `enableV3Signing`/`enableV4Signing`）。
     - `packaging`：`dex.useLegacyPackaging = true`、`jniLibs` `pickFirsts` + `useLegacyPackaging = true`
     - `buildTypes`：`debug` 与 `release`（`ndk.abiFilters`、`signingConfig`、`manifestPlaceholders["applicationName"]`、`proguardFiles`、`isMinifyEnabled = true`、`isShrinkResources = true`）
     - `flavorDimensions += "version"` 与 `productFlavors`（`$flavor`）
   - **自定义 APK 命名与产物输出（不破坏 Flutter `CopyFlutterApksTask`）**：
     - 保持 Flutter 默认输出 `build/app/outputs/flutter-apk/app-<flavor>-<buildType>.apk` 不变。
     - 通过 `androidComponents`（`onVariants` 读取真实 `applicationId`、`versionName`、`versionCode`）或在 `afterEvaluate` 中为 `assemble<Flavor><BuildType>` 挂载 `doLast` 拷贝步骤，将构建好的 APK 同步复制并重命名为：
       `build/app/outputs/apk/<flavor>/<buildType>/${flavorName}_(${versionName})_[${appId}]_${versionCode}_${buildTypeName}.apk`
     - 从而同时兼容 Flutter 3.50.1 / AGP 9.3.1 与既有 VS Code Tasks / 打包脚本的产物目录与命名约定。
   - 无需添加任何外部 Walle Maven 依赖或 JCenter 仓库镜像，也无需额外 ProGuard 规则。

2. **自动注入零依赖纯 Kotlin `WalleChannelHandler.kt` 并挂载到 `MainActivity.kt`**：
   - 递归扫描 `android/app/src/main/kotlin/` 找到 `MainActivity.kt`，解析其 `package <pkg>` 声明。
   - 在同目录写入 `WalleChannelHandler.kt`：
     - 注册 `MethodChannel("zephyr/walle")`，响应 `getChannelInfo`。
     - 内置纯 Kotlin **APK Signing Block V2/V3 解析器**：
       1. 读取 `context.applicationInfo.sourceDir`（APK 路径）。
       2. 从文件末尾定位 ZIP End of Central Directory（EOCD，魔数 `0x06054b50`，支持 ZIP comment），读取 Central Directory 偏移。
       3. 验证 Central Directory 前 16 字节为 `"APK Sig Block 42"`，读取块总大小并校验首尾大小一致。
       4. 遍历 ID-value 键值对，定位 Walle 专用块 ID `0x71777777`，以 UTF-8 解析 JSON 对象（`org.json.JSONObject`）。
       5. 提取 `channel`、`projectId`、`domain`、`uid`（不存在或为 `JSONObject.NULL` 时返回空字符串）。
       6. 所有 IO / 解析异常兜底捕获，安全返回空 Map，绝不崩溃（同时兼容 V2 与 V3 签名 APK）。
   - 更新 `MainActivity.kt`：重写 `configureFlutterEngine(flutterEngine: FlutterEngine)`，调用 `super.configureFlutterEngine(flutterEngine)` 与 `WalleChannelHandler.register(flutterEngine.dartExecutor.binaryMessenger, applicationContext)`。

---

### 4.3 多环境配置、多打包任务与通用上传通知脚本模板

#### 4.3.1 多环境配置
- 维护三套环境配置：
  - `config/dev.json`（`APP_ENV=dev`）
  - `config/test.json`（`APP_ENV=test`，新增）
  - `config/prod.json`（`APP_ENV=prod`）
- `tool/create.dart` 的 `_writeEnvFiles` 同步写出 `dev.json`、`test.json`、`prod.json`（支持命令行参数 `--channel-android`、`--channel-ios`、`--id-android`、`--id-ios`、`--test-channel-android`、`--test-id-android` 等，缺省值合理填充）。
- `distribute_options.yaml` 增加 `test` release 档位，与 `dev` / `prod` 保持一致。
- `.vscode/launch.json` 增加 `Zephyr (Test)` 调试配置。

#### 4.3.2 `.vscode/tasks.json` 多打包方式
提供 8 个开箱即用的构建/发布任务（`tool/create.dart` 自动 rebrand 显示名、flavor 与项目名）：
1. `编译 Zephyr 测试服 APK`（`config/test.json`，`flutter clean && flutter pub get && flutter build apk --release --flavor zephyr ...`，macOS 自动 `open` 输出目录）
2. `编译 Zephyr 正式服 APK`（`config/prod.json`，同上）
3. `编译 Zephyr 开发服 APK`（`config/dev.json`，同上）
4. `编译 Zephyr 正式服 IPA`（`config/prod.json`，`flutter clean && flutter pub get && flutter build ipa --release --obfuscate --split-debug-info=build/symbols ...`，macOS 自动 `open` 输出目录）
5. `编译 Zephyr 正式服 APK 并上传通知`（macOS/Linux 调 `./scripts/build_and_notify_apk.sh --env prod`，Windows 调 `build_and_notify_apk.ps1 -Env prod`）
6. `编译 Zephyr 测试服 APK 并上传通知`（`--env test` / `-Env test`）
7. `仅上传最新 APK 并发送通知`（`--env prod --skip-build`）
8. `检查 OBS 上传配置`（`--check-obs` / `-CheckObs`）

#### 4.3.3 通用打包上传与通知脚本模板（`scripts/`）
所有脚本均放入仓库 `scripts/` 目录，并由 `tool/create.dart` 复制到新项目（保留 `.sh`/`.py` 可执行权限并执行精准 rebrand）：

| 文件 | 职责 |
|---|---|
| `scripts/build_and_notify_apk.sh` | macOS/Linux 一键打包、校验、本地归档 `dist/apks/`、OBS 上传、钉钉通知脚本；支持 `--env prod\|test\|dev`、`--flavor`、`--config`、`--skip-build`、`--skip-notify`、`--check-obs`、`--project`、`--credentials`、`--no-clean`；包含信号中断保护、空闲冲突 Gradle Daemon 锁释放、产物时间戳防旧包校验 |
| `scripts/build_and_notify_apk.ps1` | Windows PowerShell 等价脚本，与 `.sh` 参数及流程对齐 |
| `scripts/obs_apk_upload.py` | 通用华为云 OBS APK 上传器（支持 `--check-config` / `--dry-run` / 实际上传），所有桶/域名/前缀/IAM 用户名/凭据均从环境变量、`~/.huawei_obs/obs.env`、`scripts/.obs.env` 或 CSV 读取，**零硬编码私有信息**。对象键固定沿用 `{prefix}/{project}/{YYYYMMDD}/{uuid4().hex}/{filename}`，公网下载链接按 `{download_base_url.rstrip('/')}/{quote(object_key, safe='/')}` 拼接 |
| `scripts/verify_config.py` | 读取 `config/<env>.json`，在正式服打包前校验 `BASE_URL` 非空、协议为 `http/https`、非 `localhost`/内网 IP/`example.com`/明显 dev/test 域名（支持 `VERIFY_ALLOW_HOSTS` 或 `--allow-example` 显式放行） |
| `scripts/requirements-obs.txt` | `esdk-obs-python==3.26.6` |
| `scripts/obs_config.example.env` | OBS 配置模板（Endpoint、Bucket、Prefix、Download Base URL、Project、IAM User、AK/SK 占位符） |
| `scripts/obs_credentials.example.csv` | 华为云 IAM 凭据 CSV 模板 |
| `scripts/notify_config.example.env` | 钉钉通知配置模板（`DINGTALK_WEBHOOK_URL`、`DINGTALK_AT_MOBILES`）；未配置 Webhook 时自动跳过通知而不中断上传流程 |

#### 4.3.4 `.gitignore` 保护
补充忽略敏感与运行态文件：
- `scripts/.obs.env`
- `scripts/.notify.env`
- `scripts/obs_credentials.csv`
- `scripts/.venv-obs/`
- `scripts/__pycache__/`

---

## 5. 调用链路、数据流与影响范围分析

### 5.1 触发入口
1. **App 启动入口**：`main()` -> `zephyr.init()`（所有平台，Android/iOS/Web/macOS/Windows）。
2. **网络请求入口**：业务调用 `zephyr.apis.client.request(...)`（触发 `baseUrl` 读取与 `headerBuilder` 组装请求头）。
3. **脚手架创建入口**：`dart run tool/create.dart` 生成新项目（配置 Android Gradle/Walle、环境变量 JSON、tasks、scripts）。
4. **本地/CI 打包与发版入口**：VS Code Tasks、直接执行 `flutter build` 或 `./scripts/build_and_notify_apk.{sh,ps1}`。

### 5.2 完整调用链路
1. **运行时配置加载链路**：
   `main()` -> `runGuardedApp()` -> `zephyr.init()` -> `Future.wait([AppConfig.init(), config.init(), tools.init(), db.init(), S.load(...)])` -> `readWalleChannelInfo()`（条件导入）：
   - Android IO：`MethodChannel('zephyr/walle').invokeMapMethod('getChannelInfo')` -> `MainActivity.configureFlutterEngine()` 注册的 `WalleChannelHandler.onMethodCall()` -> 纯 Kotlin APK Signing Block 解析器读取 `0x71777777` JSON (`channel` / `projectId` / `domain` / `uid`) -> 返回 `Map<String, String>` -> `AppConfig` 清洗校验并写入静态覆写态 -> `zephyr.apis.init()` 设置 `client.baseUrl = AppConfig.activeBaseUrl` 与 `client.headerBuilder` 读取 `AppConfig.activeChannel` / `AppConfig.activeAppId`。
   - iOS / macOS / Windows / Web：直接返回空 Map -> `AppConfig` 全量回退本地编译期常量。
2. **脚手架生成链路**：
   `tool/create.dart:main()` -> `flutter create` -> `_copyDirectory(['lib', 'assets', 'config', 'scripts', '.vscode', '.agent'])`（文本 rebrand + 保留脚本执行权限）-> `_writeEnvFiles()`（生成 `dev/test/prod.json`）-> `_configureAndroid()`（生成 keystore、AGP 9 `flavor.gradle.kts`、纯 Kotlin `WalleChannelHandler.kt`、修补 `MainActivity.kt`、`build.gradle.kts`、`AndroidManifest.xml`）。
3. **打包上传通知链路**：
   VS Code Task / CLI -> `build_and_notify_apk.{sh,ps1}` -> `verify_config.py`（prod 校验 `config/prod.json`）-> `obs_apk_upload.py --check-config` -> `flutter clean && flutter pub get && flutter build apk --release --flavor <flavor> --dart-define-from-file=config/<env>.json ...` -> 产物时间戳与大小校验 -> 本地归档 `dist/apks/` -> `obs_apk_upload.py --file <apk>` -> 读取 `.notify.env`（存在 Webhook 时发送钉钉 Markdown 通知，未配置则跳过）。

### 5.3 完整数据流与边界值处理
| 数据字段 | 来源优先级（高 -> 低） | 空值/边界/异常处理 | 消费方 |
|---|---|---|---|
| `activeBaseUrl` | Walle `domain` -> `APP_ENV` 非空时 `BASE_URL` -> 否则 `isProd ? BASE_URL : BASE_URL_DEV` | Walle `domain` 为空、仅空白或非合法 `http/https` URL 时忽略并回退本地值 | `ApiService.init()` -> `ApiClient.baseUrl`、`zephyr.config.baseUrl` |
| `activeChannel` | Walle `channel` -> `--dart-define=CHANNEL` -> 按平台选 `CHANNEL_IOS` / `CHANNEL_ANDROID` | 全部 `.trim()`；Walle 为空回退本地 | `ApiService.headerBuilder` (`channel`)、`zephyr.config.channel` |
| `activeAppId` / `activeProjectId` | Walle `projectId` -> `--dart-define=ID` -> 按平台选 `APP_ID_IOS` / `APP_ID_ANDROID` | 全部 `.trim()`；Walle 为空回退本地 | `ApiService.headerBuilder` (`appId`)、`zephyr.config.appId` |
| `walleUid` | Walle `uid` -> 默认 `''` | 非 Android 或未写入时为 `''` | 业务按需读取 `AppConfig.walleUid` / `zephyr.config.uid` |

### 5.4 上下游影响与风险规避
- **下游 API 调用方**：`ApiService` 的 `baseUrl` 和请求头键名（`channel`、`appId`）保持完全不变，历史调用方零破坏性变更；Android 打入 Walle 签名块后，请求会自动切换至覆写后的域名、渠道与 AppId。
- **并发与时序风险**：若业务代码在 `zephyr.init()` 结束前访问 `AppConfig.activeBaseUrl`，此时尚未加载 Walle，会得到本地值。现有启动链路在 `main()` 中 `await zephyr.init()` 后才 `runApp()`，时序安全；同时 `AppConfig.init()` 幂等，多次调用无副作用。
- **Gradle AGP 9.3.1 与签名兼容风险**：
  - 采用 AGP 9 标准 `ApplicationExtension` 与 `assemble` 后置拷贝任务，不依赖已移除的 `BaseAppModuleExtension` / `ApkVariantOutputImpl` 及将被移除的 `android.newDsl=false`，且不破坏 Flutter 3.50.1 自带的 `flutter-apk` 输出流。
  - 签名配置保持最新默认（V2 + V3 开启），并在 `flavor.gradle.kts` 附注如何按需关闭 V3/V4（以防个别老流水线仍使用经典 `walle-cli`）。
  - 纯 Kotlin APK Signing Block 解析器不依赖 JCenter，可同时解析 V2 与 V3 签名 APK 中的 `0x71777777` 通道块。
- **敏感信息泄露风险**：脚本中严禁出现真实 AK/SK、Webhook、手机号与业务桶名；`.gitignore` 强制忽略 `.obs.env`、`.notify.env`、`obs_credentials.csv`、`.venv-obs/`。
- **未覆盖/需注意部分**：
  - 本次验证环境无真实华为云 OBS 密钥与钉钉机器人，上传与通知将以 `--check-config` / `--dry-run` / 单元测试方式验证，真实线上推送需由使用方填入 `.obs.env` 与 `.notify.env` 后做一次实测。
  - 真实服务端 Walle 二次打包（`walle-cli` 写入 V2 签名块）需在派生出的 Android APK 上由发版流水线或本地 `walle-cli` 做一次端到端真机回归验证。

---

## 6. 留给实施者的事项（Left to the Builder）
- `AppConfig` 单元测试文件结构与 mock loader 写法。
- `verify_config.py`、`obs_apk_upload.py` 的具体 CLI 参数文案与错误提示细节。
- `README.md` / `README_CN.md` / `.agent/skills/coding_standards/rules/data_and_utilities.md` 的文档同步更新。

---

## 7. 验证方案
1. **Dart 静态分析与单元测试**：
   - `flutter analyze` 无 warning/error。
   - 新增 `test/core/app_config_test.dart`：覆盖默认回退、Walle 全字段覆写、Walle 部分字段覆写（空字符串/纯空白回退本地）、非法 `domain` 过滤、异常 loader 降级、幂等 `init()`，以及 `ApiService` 请求头与 `baseUrl` 同步验证。
2. **脚本静态与运行态校验**：
   - `bash -n scripts/build_and_notify_apk.sh` 语法检查。
   - `python3 -m py_compile scripts/obs_apk_upload.py scripts/verify_config.py` 与 Python 单元测试/CLI `--help` / `--dry-run` / `verify_config.py` 正反用例校验。
3. **脚手架端到端验证**：
   - 使用 `dart run tool/create.dart` 在临时目录生成测试项目（含 `android,ios`），验证：
     - `config/{dev,test,prod}.json`、`scripts/*`、`.vscode/tasks.json` 正确生成且完成 rebrand、无残留 `zephyr` 错误替换。
     - `android/app/flavor.gradle.kts`、`WalleChannelHandler.kt`、`MainActivity.kt` 正确生成且语法无误。
     - 生成项目通过 `flutter analyze`、`flutter test`，并校验 Android Gradle 配置/编译及纯 Kotlin Walle 解析逻辑（验证后清理临时目录）。
