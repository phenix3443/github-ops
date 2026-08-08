---
name: repo-governance
description: 用 GitHub 管理一个项目的完整生命周期——建仓与可见性、分支策略与 rulesets、README 与 docs 目录该怎么分层、ADR 决策记录、issue 表单与 label 分类法、PR 模板与评审、里程碑与 Projects、SemVer 与 Conventional Commits 发版、CHANGELOG、密钥扫描与 Dependabot、Actions 安全加固、交付给客户前的收尾。当用户说建个仓库、新项目起步、这个 repo 怎么组织、README 该写什么、docs 目录放什么、issue 怎么管、加个 label、写 PR 模板、发版本、打 tag、写 CHANGELOG、配分支保护、开 Dependabot、仓库交接、开源出去时使用。也在**任何时候要动 .github/ 目录、要新建仓库、要发布版本、或者要判断某份文档该放仓库还是放别处**时使用。写 README 或整理 docs 目录之前必读——不要凭感觉堆文件。
---

# GitHub 项目治理

## 这个技能解决什么

用 GitHub 管项目时，大量决定是**一次性做错、长期承担代价**的：仓库建在个人名下还是组织下、
README 写成什么样、文档放哪一层、label 怎么分类、版本号谁来定。

这些决定单看都不难，难在**没有依据时会凭感觉做**，而凭感觉做出来的结构半年后没人（包括自己）
能维护。这个技能提供的是依据。

## 先定场景，再选配置

同一套「最佳实践」在不同场景下差别巨大。**开源社区那套（CODE_OF_CONDUCT、
贡献者公约、issue 模板防灌水）搬到单人私有仓库，只会得到一堆没人读的文件。**

动手前先判断落在哪一档：

| 场景 | 特征 | 配置强度 |
|---|---|---|
| **A · 个人项目** | 只有自己，不交付 | 最小：README + .gitignore + CHANGELOG |
| **B · 客户项目** | 私有，最终可能交付给客户 | 中等：+ docs/ 分层 + ADR + rulesets + 密钥扫描 |
| **C · 团队协作** | 多人写同一个仓库 | 完整：+ issue/PR 模板 + label + CODEOWNERS + 必需检查 |
| **D · 公开开源** | 外部贡献者 | 完整 + 社区健康文件 + SECURITY.md + 行为准则 |

**默认按 B 做。** 多数项目起步时以为是 A，后来变成 B —— 而 A 升 B 的成本很低，
B 降 A 只是删几个文件。反过来，一开始按 D 建，会留下一堆永远为空的模板。

判断不了就问用户一句：「这个仓库最终会交给别人吗？」

## 生命周期与对应的参考文档

每一阶段的具体做法在 `references/` 下。**不要凭记忆做，读对应那份**——
GitHub 的功能变化很快（例如分支保护规则已被 rulesets 取代），凭印象操作会用上过时做法。

| 阶段 | 做什么 | 读 |
|---|---|---|
| 建仓 | 可见性、命名、分支策略、rulesets、CODEOWNERS | [repo-setup.md](references/repo-setup.md) |
| 写文档 | README 分层、docs/ 三类目录、ADR | [docs-structure.md](references/docs-structure.md) |
| 日常协作 | issue 表单、label 分类法、PR 模板、triage | [issues-and-prs.md](references/issues-and-prs.md) |
| 发版 | SemVer、Conventional Commits、CHANGELOG、release | [releases.md](references/releases.md) |
| 安全 | 密钥扫描、Dependabot、SECURITY.md、权限 | [security.md](references/security.md) |
| 自动化 | Actions 加固、必需检查、常用工作流 | [actions.md](references/actions.md) |
| 交付 | 交给客户或开源前的收尾清单 | [handoff.md](references/handoff.md) |

`assets/` 里有可直接复制的模板（issue 表单、PR 模板、ADR 模板、label 分类法）。
`scripts/bootstrap_repo.sh` 幂等地把一套配置应用到现有仓库。

## 三条贯穿始终的判断

### 一、每份文档只回答一类问题

文档失效最常见的原因不是过时，是**一份文件同时回答四类问题**，
读的人找不到自己要的那句。Diátaxis 把它拆成四类：

| 类型 | 回答 | 读者状态 |
|---|---|---|
| Tutorial | 我怎么学会 | 新手，需要被牵着走 |
| How-to | 我怎么完成这个任务 | 已懂，正在做事 |
| Reference | 它到底是什么 | 工作中查阅，要精确 |
| Explanation | 为什么是这样 | 想理解，不在做事 |

**README 不属于这四类，它是入口。** 它的职责是让人三十秒内判断
「这是什么、要不要用、怎么跑起来」，其余全部链出去。

写文档前先问：这段话是给「正在做事的人」还是「想理解的人」看的？
两者混写，两边都读不下去。

### 二、区分「当前是什么」和「怎么走到这一步」

`docs/` 描述**当前**架构，用现在时。
「某个决定什么时候被什么推翻」是演进，属于 ADR 或变更记录。

混在一起的后果是读的人分不清哪句是现状、哪句是历史，
只能整篇重读一遍才敢用。

### 三、配置要能被重放

手工在 GitHub 网页上点出来的设置，换个仓库要重点一遍，而且没人记得点过什么。
凡是能落成文件的都落成文件：

- rulesets → 可导出 JSON，`gh api` 导入
- label → `assets/labels.json`，脚本批量创建
- issue 模板、PR 模板、Dependabot、Actions → 本来就是文件

这条和「改动固化」是同一个道理：**手工做过的事没写回配置，等于没做。**

## 常见的过度设计

见到下面这些，先问一句「这个项目真的需要吗」：

| 症状 | 什么时候才需要 |
|---|---|
| 六个 label 分类、三十个 label | 至少两个人同时在 triage |
| CODE_OF_CONDUCT | 有外部贡献者 |
| 完整的 issue 表单（十个字段） | 收到过质量差的 issue |
| Projects v2 看板 | milestone 已经不够用 |
| 多包 monorepo 发版工具 | 真的有多个包要独立版本 |
| 每个改动都写 ADR | 只有「改变结构、难以回退」的决定才值得 |

**结构的价值在于被使用。** 建了没人填的模板、没人看的看板，
比不建更糟——它们让仓库看起来井井有条，实际信息全在别处。

## 用 gh CLI 而不是网页

绝大多数配置能用 `gh` 完成，能自动化就不要让用户去网页上点。
每份 reference 里都给了对应命令。常用的几条：

```bash
gh repo create <org>/<name> --private --clone            # 建仓
gh repo edit --enable-issues --delete-branch-on-merge     # 基础设置
gh label create "type: bug" --color d73a4a --description "..."
gh api repos/{owner}/{repo}/rulesets --method POST --input ruleset.json
gh release create v1.2.0 --generate-notes                 # 发版
gh api repos/{owner}/{repo}/automated-security-fixes -X PUT   # 开 Dependabot 安全更新
```

需要浏览器的只有几件：安装 GitHub App、组织级付费功能、以及某些需要 SSO 的操作。
遇到这些再交回用户，其余自己做完。
