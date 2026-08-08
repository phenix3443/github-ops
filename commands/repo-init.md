---
description: 给当前仓库配好基础治理：合并策略、分支保护、Dependabot、label、issue/PR 模板
---

按 `repo-governance` 技能给当前仓库做基础配置。

步骤：

1. 先判断场景档位（个人 / 客户 / 团队 / 开源）。判断不了就问用户一句
   「这个仓库最终会交给别人吗？会开源吗？」——**不要默认按开源档配**，
   那会留下一堆永远为空的模板。
2. 读 `skills/repo-governance/references/repo-setup.md`
3. 跑 `scripts/bootstrap_repo.sh <owner/repo>`，按档位决定加不加
   `--with-labels` / `--with-templates`
4. 报告实际改了什么、哪些因为套餐限制降级了

$ARGUMENTS
