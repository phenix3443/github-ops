# Issue、Label 与 PR

## Issue 是给谁看的

先想清楚这个仓库的 issue 有没有外部读者：

| 场景 | issue 的作用 | 要不要模板 |
|---|---|---|
| 单人项目 | 自己的待办 | 不要。模板只会拖慢自己记一笔 |
| 客户项目 | 需求与缺陷的**留痕**，可能给客户看 | 要，但只要两个：缺陷、需求变更 |
| 团队 | 协作单元 | 要，字段要够但别超过六个 |
| 开源 | 过滤低质量提报 | 要，用表单强制必填字段 |

**单人项目不要建 issue 模板。** 给自己记一条待办要先填五个字段，
结果就是不再用 issue，改用脑子记。

## Issue 表单（YAML）优于 Markdown 模板

两种都放在 `.github/ISSUE_TEMPLATE/`：

- `*.md` —— 旧式，只是预填正文，用户可以删光
- `*.yml` —— 表单，字段可设必填、可做下拉，**结构化程度高得多**

新项目一律用 `.yml`。可用字段类型：
`markdown`（静态说明）、`input`（单行）、`textarea`（多行）、
`dropdown`（下拉）、`checkboxes`（勾选）。

顶层键：`name` `description` `title` `labels` `projects` `assignees` `type` `body`。

模板见 `assets/issue-forms/`，直接复制过去改。

### config.yml

```yaml
blank_issues_enabled: false        # 强制走模板
contact_links:
  - name: 使用问题
    url: https://github.com/<org>/<repo>/discussions
    about: 不确定是不是缺陷，先来这里问
```

`blank_issues_enabled: false` 只对外部人生效 ——
有写权限的人始终能开空白 issue，所以不会挡住自己。

## Label 分类法

**用前缀分类**，否则 label 列表很快变成一堆没有结构的彩色词。
常见分类轴：

| 前缀 | 用途 | 什么时候需要 |
|---|---|---|
| `type:` | 是什么（bug / feature / docs / chore） | 几乎总是 |
| `area:` | 在哪个模块 | 代码分区明显时 |
| `priority:` | 多急 | 待办多到排不过来时 |
| `status:` | 卡在哪（blocked / needs-info） | 有等待第三方的情况 |

约定：**全小写**（好打、不与正文竞争），前缀 + 冒号 + 空格。

`assets/labels.json` 是一份最小可用分类法（12 个），批量导入：

```bash
jq -c '.[]' assets/labels.json | while read -r l; do
  name=$(jq -r .name <<<"$l"); color=$(jq -r .color <<<"$l"); desc=$(jq -r .description <<<"$l")
  gh label create "$name" --color "$color" --description "$desc" --force
done
```

**不要一次建三十个 label。** 起步只建 `type:` 那一组，
等到真的因为「找不到某类 issue」而痛了，再加一个轴。
没被用过的 label 是纯噪音。

GitHub 默认那批（`duplicate` `wontfix` `invalid` `help wanted`…）
大部分对私有项目无意义，删掉：

```bash
for l in duplicate invalid wontfix "help wanted" "good first issue" question; do
  gh label delete "$l" --yes 2>/dev/null
done
```

## Milestone 还是 Projects

**先用 milestone。** 它简单、和 issue 天然关联、能直接看完成度。

| 工具 | 适合 |
|---|---|
| Milestone | 一次发布、一个迭代的范围。**默认选这个** |
| Projects v2 | 需要跨仓库、需要自定义字段、需要看板/路线图视图 |

Projects v2 强大但要维护。**milestone 已经不够用了再上**，
判断标准是：你是否需要「按状态列看」或「跨仓库汇总」。

```bash
gh api repos/<org>/<repo>/milestones --method POST \
  -f title="v0.2 · 客户验收" -f due_on="2026-09-01T00:00:00Z"
```

## Triage

新 issue 进来要做三件事：**分类、定优先级、决定要不要做**。

固定节奏（每周一次即可）比随时处理更省心 —— 随时处理会不断打断手上的活。

三个常被忽略的动作：

**及时关闭。** 不做的 issue 要**明确关掉并说明原因**，不要挂着。
挂着的 issue 会让整个列表失去信号 —— 打开 issue 列表看到四十条，
其中三十条永远不会做，你就不会再打开它了。

**写清楚为什么不做。** 「超出当前范围，见 <文档链接>」比直接关掉好得多。
把判断依据写进文档，关闭时引用它 —— 这样拒绝的是标准，不是人。

**大 issue 要拆。** 一个做两周的 issue 无法评估进度，也无法并行。
拆成能在一两天内做完的，PR 也会跟着变小、变得能评审。

## PR

### 模板

`.github/pull_request_template.md`。**短**——
每多一个字段，就多一分被无视的可能。见 `assets/pull_request_template.md`。

核心只有三块：改了什么、为什么、怎么验证的。

### 标题

用 Conventional Commits 格式（见 `releases.md`），
因为 squash merge 时 PR 标题会成为 commit message：

```
feat(auth): 邮箱验证码登录
fix(mail): 标题里不再带验证码
docs: 补充部署步骤
```

### 一个 PR 一个逻辑变更

顺手改的东西单独开 PR。混在一起的后果是评审者只能整体通过或整体拒绝，
而通常他只对其中一半有意见。

### 关联 issue

PR 描述里写 `Closes #12`，合并时自动关闭。
支持的关键词：`close/closes/closed`、`fix/fixes/fixed`、`resolve/resolves/resolved`。

### 常用命令

```bash
gh pr create --fill                          # 用 commit 信息填充
gh pr create --title "feat: ..." --body "..."
gh pr view --web
gh pr checks                                 # 看 CI
gh pr merge --squash --delete-branch
```
