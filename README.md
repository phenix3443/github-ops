# github-ops

用 GitHub 管一个项目的完整生命周期。与具体业务无关，**任何 GitHub 项目都能用**，
私有和公开都适用。

## 它解决什么

用 GitHub 时大量决定是**一次做错、长期承担代价**的：仓库建在哪、README 写什么、
文档放哪一层、label 怎么分、版本号谁定。单看都不难，难在没有依据时会凭感觉做，
而凭感觉做出来的结构半年后没人能维护。

这个插件提供依据，并且把能自动化的部分自动化。

## 安装

```bash
/plugin marketplace add phenix3443/github-ops
/plugin install github-ops@github-ops
```

## 命令

| 命令 | 作用 |
|---|---|
| `/repo-init` | 给当前仓库配基础治理：合并策略、分支保护、Dependabot、label、模板 |
| `/repo-audit` | 体检：治理、文档、安全有什么缺口，按重要性排序 |
| `/lsp-setup` | 检测项目语言，装缺失的 language server |
| `/release` | 发版：定版本号、更新 CHANGELOG、打 tag、建 release |

## 技能

| 技能 | 覆盖 |
|---|---|
| `repo-governance` | 建仓、文档分层、issue/PR、发版、安全、Actions、交付收尾 |
| `lsp-setup` | 语言服务器与项目检查工具 |
| `plugin-harvest` | 把踩到的坑沉淀回这个插件（提案制，不自动提交） |

## 设计取舍

**按场景分档，不是一套配置走天下。** 开源社区那套（CODE_OF_CONDUCT、
贡献者公约、防灌水模板）搬到单人私有仓库，只会得到一堆没人读的文件。
技能里有四档（个人 / 客户 / 团队 / 开源），默认按「客户项目」配。

**结构的价值在于被使用。** 建了没人填的模板、没人看的看板，比不建更糟——
它们让仓库看起来井井有条，实际信息全在别处。技能里专门列了六条常见的过度设计。

**能落成文件的都落成文件。** 手工在网页上点出来的设置，换个仓库要重点一遍，
而且没人记得点过什么。rulesets、label、模板都可以脚本化。

**自迭代是提案制。** 这个插件被所有项目加载，错了会同时污染所有项目，
而且错误会以「规范」的面目出现。所以 `plugin-harvest` 只改工作树、出 diff，
由使用者确认后提交。

## 自动更新提示

`SessionStart` 钩子每天最多查一次远端 release，有新版才提示，
网络失败一律静默。用 `/plugin update github-ops` 更新。

## 结构

```
skills/          技能，含 references/ 与 assets/
commands/        slash 命令
hooks/           SessionStart 更新检查
scripts/         bootstrap_repo.sh、setup_lsp.sh、check_update.sh
```
