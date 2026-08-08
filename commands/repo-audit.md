---
description: 体检当前仓库：治理配置、文档结构、安全设置有没有缺口
---

对当前仓库做一次体检，输出**有依据的缺口清单**，不要泛泛而谈。

检查这几项，每项给出实际值而不只是「有/无」：

```bash
gh repo view --json nameWithOwner,visibility,defaultBranchRef,deleteBranchOnMerge,hasIssuesEnabled
gh api repos/{owner}/{repo}/rulesets --jq '.[].name'
gh api repos/{owner}/{repo}/vulnerability-alerts -i | head -1
gh label list --limit 100
ls -a .github/ 2>/dev/null
ls docs/ 2>/dev/null
```

对照 `skills/repo-governance/` 里各 reference 的检查清单。

输出要求：

- **按重要性排序**，不按检查顺序
- 每条说清「现在是什么、应该是什么、为什么」
- **明确区分「缺失」和「不需要」** —— 单人私有仓库没有 CODE_OF_CONDUCT
  不是缺口，是正确的
- 能自动修的直接给命令，需要用户决策的单独列出

$ARGUMENTS
