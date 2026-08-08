# 目录结构

```
.claude-plugin/
├── plugin.json        插件清单，版本号的唯一来源
└── marketplace.json   自托管市场清单，条目中不写 version

skills/<name>/
├── SKILL.md           技能主体，不超过 500 行
├── references/        按领域拆分的详细规范，按需加载
└── assets/            可直接复制的模板

commands/*.md          slash 命令，需 YAML frontmatter 声明 description
hooks/hooks.json       钩子声明
scripts/*.sh           可执行脚本，需具备执行权限
.github/scripts/       CI 校验脚本
```

## 约束

以下由 `.github/scripts/validate.py` 强制，CI 中执行：

| 约束 | 原因 |
|---|---|
| `plugin.json` 的 name 为 kebab-case、version 为 semver | 插件加载器要求 |
| `marketplace.json` 条目不含 version | 版本号双写会产生歧义 |
| 技能目录名与 frontmatter 的 name 一致 | 不一致时技能无法加载 |
| description 不少于 60 字 | 描述是触发的唯一依据，过短会漏触发 |
| SKILL.md 不超过 500 行 | 超出应拆分至 references/ |
| 命令文件含 frontmatter | 缺失则不显示 description |
| 脚本具备执行权限 | 否则钩子调用失败 |
| 不含未脱敏的客户名、真实域名、邮箱 | 插件为通用工具，可能被分享 |

## 版本

遵循 SemVer。判断依据：

- MAJOR：删除或改变既有规范的含义，使用者需要调整已有做法
- MINOR：新增技能、命令或规范条目
- PATCH：修正错误、补充说明，不改变既有含义

发布必须创建 GitHub release —— `check_update.sh` 依据 release 判断新版本，
仅推送 tag 不会触发更新提示。
