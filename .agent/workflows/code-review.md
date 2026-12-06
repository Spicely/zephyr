---
description: 审核代码变更（Code Review）
---

# Code Review Workflow

1. 查看当前工作区变更文件与差异：`git status` 与 `git diff HEAD`。
2. 对照 `.agent/skills/coding_standards/SKILL.md` 与 `.agent/skills/page_creation/SKILL.md` 检查状态生命周期、异常处理、内存释放与路由封装，按 🔴 Critical / 🟡 Major / 🔵 Minor 输出审查结论。
