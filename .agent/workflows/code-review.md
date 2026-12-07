---
description: 审核代码变更（Code Review）
---

# Code Review Workflow

1. 查看当前工作区变更文件与差异：`git status` 与 `git diff HEAD`，并执行 `flutter analyze` 确保零错误、零警告、零废弃 API 提示。
2. 对照 `.agent/skills/coding_standards/SKILL.md` 与 `.agent/skills/page_creation/SKILL.md` 重点核查：
   - **组件分类目录规范**：`lib/widgets/` 下禁止直接散放单文件组件，所有通用组件必须归入对应职责子目录（`buttons/`、`dialogs/`、`feedback/`、`forms/`、`layout/`、`media/`、`tiles/`）。
   - **统一多语言规范**：所有多语言文案必须配置在 `lib/l10n/intl_*.arb` 并通过生成的 `S.of(context)` / `S.current` 读取，语言切换统一经由 `globalControllerProvider` 驱动 `MaterialApp.router(locale: ...)`，严禁自建独立的多语言字典类或硬编码双语分支。
   - **UI 与新 API 规范**：是否统一使用 `package:material_ui/material_ui.dart` / `package:cupertino_ui/cupertino_ui.dart`、`PopScope`、`Color.withValues(alpha: ...)`、`Switch.adaptive(activeTrackColor: ...)`，无任何 `deprecated_member_use`。
   - **生命周期与重建安全**：`Notifier.build()` 内初始化的资源是否使用 `late`（而非 `late final`）并通过 `ref.onDispose` 释放；异步挂起后是否校验 `if (!ref.mounted) return;`。
   - **架构边界与路由封装**：顶层路由页是否包裹 `PageShell`；确认弹窗是否统一通过 `ConfirmDialog.show` / `SmartDialog` 唤起；Page / Controller / Dialog 是否全部通过 `NavigationMixin` 跳转而未直接调用 `AppRouter.router`；注释是否简洁无 ASCII 分割横幅。
3. 按 🔴 Critical / 🟡 Major / 🔵 Minor 输出审查结论。
