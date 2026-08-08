# 安全与依赖

## 先看清楚哪些是免费的

私有仓库和公开仓库的可用范围差别很大，配之前先确认，
否则会给出「去设置里打开 X」而那个开关根本不存在。

| 功能 | 公开仓库 | 私有仓库 |
|---|---|---|
| 依赖图 | 免费 | 免费 |
| Dependabot alerts | 免费 | 免费 |
| Dependabot 安全更新 | 免费 | 免费 |
| Dependabot 版本更新 | 免费 | 免费 |
| 依赖审查（PR 里看依赖变化） | 免费 | 需付费 |
| 密钥扫描 | 免费 | 需付费（Secret Protection） |
| 推送保护 | 免费 | 需付费 |
| 代码扫描 CodeQL | 免费 | 需付费 |
| 私密漏洞报告 | 免费 | 不适用 |

**私有仓库拿不到密钥扫描**，所以要靠本地手段补（见下）。

## 最低配置

任何仓库都该开的两条：

```bash
gh api repos/{owner}/{repo}/vulnerability-alerts -X PUT        # Dependabot alerts
gh api repos/{owner}/{repo}/automated-security-fixes -X PUT    # 自动开修复 PR
```

验证（204 表示已开）：

```bash
gh api repos/{owner}/{repo}/vulnerability-alerts -i | head -1
```

## Dependabot 版本更新

`.github/dependabot.yml`：

```yaml
version: 2
updates:
  - package-ecosystem: npm
    directory: /
    schedule: { interval: weekly }
    open-pull-requests-limit: 5
    groups:
      minor-and-patch:
        update-types: [minor, patch]

  - package-ecosystem: github-actions
    directory: /
    schedule: { interval: weekly }
```

两个要点：

**用 `groups` 合并 PR。** 不分组的话每个依赖一个 PR，
一周十几个，最后没人看 —— 淹没等于关闭。

**别忘了 `github-actions` 这一条。** Actions 本身就是依赖，
而且是供应链攻击的常见入口。

## 私有仓库的密钥防护

拿不到 GitHub 的密钥扫描，用两层本地防护：

**pre-commit 钩子** —— 提交前扫。gitleaks 是常用选择：

```yaml
# .pre-commit-config.yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.28.0
    hooks: [{ id: gitleaks }]
```

**CI 里再扫一遍** —— 钩子可以被 `--no-verify` 绕过，CI 不能。

⚠️ gitleaks 在 `pull_request` 事件下需要 `pull-requests: read` 权限，
默认 `GITHUB_TOKEN` 不含，会 403。这个坑只在第一个 PR 时暴露，
因为之前一直只在 push 到 main 上跑过。

## 密钥已经进了历史怎么办

**改 `.gitignore` 不会追溯清理历史。** 正确顺序：

1. **先轮换密钥**。这是唯一真正解决问题的一步 ——
   假设它已经泄漏，因为你不知道谁 clone 过
2. 再决定要不要清理历史（`git filter-repo` 或 BFG）
3. 清理历史会改写所有 commit hash，协作者必须重新 clone

顺序不能反。先花两小时清历史再去轮换密钥，那两小时里密钥一直是活的。

## SECURITY.md

只有**公开仓库**才需要 —— 它告诉外部研究者怎么私下报漏洞。
私有客户项目不需要。

放在根目录、`.github/` 或 `docs/`。内容：支持的版本、报告渠道、预期响应时间。

公开仓库同时开启私密漏洞报告：

```bash
gh api repos/{owner}/{repo}/private-vulnerability-reporting -X PUT
```

## 权限最小化

**token**：按用途和环境分开，不复用。列清楚需要的 scope，
不要接受「给我一个全权限 token」这种省事做法。

能用 OAuth 就不用长期 token —— 长期 token 是资产，OAuth 是会话。

**Actions 的 `GITHUB_TOKEN`**：默认往往是全读写。
在组织或仓库设置里改成只读，再由各工作流按需声明（见 `actions.md`）。

**协作者**：给最小角色。Triage 能管 issue 但不能推代码，
多数「帮忙看看」的人用这个就够。

## 公开之前

private → public 之前必须过一遍，**因为历史是公开的**：

- [ ] 全历史扫过密钥（`gitleaks detect --log-opts="--all"`）
- [ ] 没有客户名、真实域名、内部地址
- [ ] issue 和 PR 里没有敏感讨论（这些也会一起公开）
- [ ] `.env.example` 里是占位符不是真值
- [ ] 加 LICENSE
- [ ] 加 SECURITY.md 和私密漏洞报告

**扫的是全历史，不是当前工作树。** 当前干净不代表历史干净，
而公开之后整个历史都能被翻。
