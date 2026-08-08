---
description: 检测当前项目用到的语言，装缺失的 language server
---

跑 `scripts/setup_lsp.sh` 检测，然后：

- 有缺失且用户没说别装 → 加 `--install` 装上
- 有插件未启用 → 给出 `/plugin install` 命令
- 全部就绪 → 一句话报告，不要展开

细节见 `skills/lsp-setup/SKILL.md`。

$ARGUMENTS
