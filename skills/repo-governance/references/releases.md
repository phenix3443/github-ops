# 版本与发布

## SemVer

`MAJOR.MINOR.PATCH`：

| 位 | 什么时候加 |
|---|---|
| MAJOR | 破坏兼容 —— 使用者必须改代码才能升级 |
| MINOR | 加功能，向后兼容 |
| PATCH | 修 bug，向后兼容 |

`0.y.z` 阶段允许任何改动，公开 API 稳定后发 `1.0.0`。

**判断 MAJOR 的唯一标准是「使用者要不要改代码」**，不是改动大小。
内部重构一万行、外部接口没变，是 PATCH。
改一个字段名、使用者要跟着改，是 MAJOR。

## Conventional Commits

commit message 结构化，让工具能推断版本号和生成 CHANGELOG：

```
<type>[optional scope]: <description>

[optional body]

[optional footer]
```

常用 type：`feat`（→ MINOR）、`fix`（→ PATCH）、
`docs` `style` `refactor` `perf` `test` `build` `ci` `chore`（不影响版本）。

破坏性变更**两种写法**，效果一样（→ MAJOR）：

```
feat!: 移除 v1 接口

feat: 移除 v1 接口

BREAKING CHANGE: /api/v1/* 全部下线，改用 /api/v2/*
```

⚠️ **部分 commitlint 配置会拒绝 `!` 写法**，那种项目只能用 `BREAKING CHANGE:` footer。
先看项目里有没有 commitlint 配置，别假设。

### 描述怎么写

写**做了什么**，不写做了哪些文件的改动。祈使句，不加句号。

```
✅ fix: 登录邮件标题不再包含验证码
❌ fix: 修改了 mail.js
❌ fix: 修复了一些问题
```

body 用来写**为什么**——半年后看 `git log`，「为什么」比「什么」有用得多。

## CHANGELOG

即使有自动生成的 release notes，也建议维护 `CHANGELOG.md` ——
它在仓库里、能被 diff、不依赖 GitHub。

格式参考 [Keep a Changelog](https://keepachangelog.com/)：
按版本倒序，每版分 `新增` / `变更` / `修复` / `移除` / `安全`。

**写给使用者，不写给自己。** 判断标准：这条变化会让使用者改变行为吗？
内部重构不进 CHANGELOG，除非它改变了性能或行为。

```markdown
## [0.2.0] - 2026-08-08

### 新增
- 邮箱验证码登录，答案与验证过的邮箱关联

### 变更
- **破坏性**：`/api/a` 返回结构改为 `submitters[]`，
  原顶层 `latest` 与 `responses` 移除

### 修复
- 登录邮件标题不再包含验证码
```

破坏性变更要**显式标出并说明怎么迁移**，这是 CHANGELOG 最重要的用途。

## 发布

### 手工（小项目够用）

```bash
git tag -a v0.2.0 -m "v0.2.0"
git push origin v0.2.0
gh release create v0.2.0 --generate-notes        # 用 PR 标题自动生成
gh release create v0.2.0 --notes-file CHANGELOG-0.2.0.md
```

`--generate-notes` 依赖 PR 标题质量 —— 这是 PR 标题要用
Conventional Commits 的另一个理由。

可以用 `.github/release.yml` 控制自动生成的分组：

```yaml
changelog:
  categories:
    - title: 新增
      labels: ["type: feature"]
    - title: 修复
      labels: ["type: bug"]
    - title: 其他
      labels: ["*"]
```

### 自动

| 工具 | 机制 | 适合 |
|---|---|---|
| release-please | 读 commit，维护一个长期存在的「release PR」，**你决定何时合并** | 想自动化但要保留发版时机控制。**多数项目的默认选择** |
| semantic-release | 合并到 main 立即发版 | 持续交付，不需要人工卡点 |
| changesets | 开发时声明变更意图，多包各自版本 | monorepo 多包独立发版 |

单包项目从 `release-please` 开始。**不要一上来就上 changesets** ——
它的价值在多包独立版本，单包用它只是多一道手续。

## Tag

- 前缀 `v`：`v1.2.0`
- 用附注 tag（`-a`），不用轻量 tag —— 附注 tag 带作者和日期
- **tag 推上去就不要移动**。已发布的 tag 被移动会让所有拉过它的人处于不一致状态；
  发错了就发一个新的 patch 版本

## 预发布

```
v1.0.0-alpha.1    内部
v1.0.0-beta.1     小范围外部
v1.0.0-rc.1       候选发布
```

```bash
gh release create v1.0.0-rc.1 --prerelease --generate-notes
```

## 发布前检查

- [ ] CHANGELOG 已更新，破坏性变更已标注并写了迁移方法
- [ ] 版本号在该在的地方（`package.json` / `plugin.json` / …）
- [ ] CI 全绿
- [ ] 破坏性变更在 commit message 里有 `!` 或 `BREAKING CHANGE`
- [ ] 文档里的版本相关表述已同步
