# 1.0.0

- 重塑工程为 **Zephyr** 零 Mason 可直接运行母版架构，净精简超 54% 代码与 79 个冗余文件。
- 新增零依赖单文件脚手架 `tool/create.dart` 与按需可插拔支付模块（支付宝 / 微信支付 / 应用内购）。
- 重构连接池化 `ApiClient`、零二次解码 `CachedImage`、Isolate 缓存统计与 `config/*.json` 原生环境驱动，修复 28 项边界与状态漏洞。
