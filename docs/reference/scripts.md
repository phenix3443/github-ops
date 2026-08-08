# 脚本

## bootstrap_repo.sh

将治理配置幂等地应用到已存在的仓库。

```
bootstrap_repo.sh <owner/repo> [--with-labels] [--with-templates] [--dry-run]
```

| 参数 | 作用 |
|---|---|
| `--with-labels` | 删除 GitHub 默认 label，导入分类法中的 10 个 |
| `--with-templates` | 将 issue 与 PR 模板写入当前工作树，不提交 |
| `--dry-run` | 打印将执行的命令，不实际执行 |

**幂等**：可重复执行。已符合预期的配置跳过并标记为 `·`，变更的标记为 `✓`。

处理内容：

1. 合并策略 —— 仅允许 squash，合并后删除分支
2. Dependabot alerts 与安全更新
3. 默认分支 ruleset —— 禁止删除、禁止 force push
4. label（需 `--with-labels`）
5. issue 与 PR 模板（需 `--with-templates`，且须在仓库根目录执行）

**降级行为**：私有仓库创建 ruleset 返回 403 时，自动安装本地 `pre-push` 钩子，
阻止对默认分支的 force push 与删除。该钩子可被 `--no-verify` 绕过，
防护对象是误操作而非恶意操作。

依赖：`gh`（已登录）、`jq`。

## setup_lsp.sh

检测项目使用的语言，检查对应 language server 是否安装。

```
setup_lsp.sh [--install]
```

不带参数时仅检测并报告；`--install` 安装缺失项。

检测方式为统计各扩展名的文件数，排除 `node_modules`、`dist`、`target`、
`vendor`、`venv` 等目录。文件数为 0 的语言不显示。

同时检查对应的官方 LSP 插件是否已在 `~/.claude/settings.json` 中启用。
JSON、YAML、Bash 无官方插件，仅检查 server。

## check_update.sh

`SessionStart` 钩子调用，检查远端是否有新版本。

行为：

- 每 24 小时至多检查一次，时间戳存于 `~/.cache/github-ops/last-check`
- `gh` 或 `jq` 缺失、未登录、网络超时（5 秒）均静默退出
- 仅在远端版本高于本地时输出，通过 `hookSpecificOutput.additionalContext`
  传递给模型，由模型择机告知使用者
- 版本比较按 SemVer 三段数值进行，不使用字符串比较

退出码恒为 0，不会因失败中断会话启动。
