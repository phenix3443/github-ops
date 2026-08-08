# 变更记录

## [0.2.1] - 2026-08-08

### 修复

- 修正 rulesets 的套餐说明。原文只写「私有仓库需要 Pro」，不完整：
  个人私有仓库需要个人 Pro，组织私有仓库需要组织 Team，两者独立计费。
  升级个人 Pro 后组织仓库仍返回 403。已在两类仓库上分别实测确认
- `bootstrap_repo.sh` 降级时区分仓库归属，分别提示需要 Pro 还是 Team

## [0.2.0] - 2026-08-08

### 新增

- `docs/` 三层结构：`explanation/` 设计取舍与适用边界，`reference/` 目录结构与脚本参数
- LICENSE（MIT）、SECURITY.md
- issue 与 PR 模板

### 变更

- 仓库改为公开。公开后 rulesets 免费，默认分支保护已实际生效，不再降级为本地钩子
- README 按 `docs-structure.md` 的规范重写：补齐「它解决什么问题 / 快速开始 /
  开发 / 许可」四节，移除口语化表述。原版本未通过插件自身的 README 标准

## [0.1.1] - 2026-08-08

### 修复

- `bootstrap_repo.sh` 找不到 assets：技能目录重组后路径未同步

## [0.1.0] - 2026-08-08

首个版本。

### 技能

- `repo-governance` —— 建仓与 rulesets、README 与 docs 三层分层、ADR、
  issue 表单与 label 分类法、PR 与评审、SemVer 发版、密钥扫描与 Dependabot、
  Actions 加固、交付收尾。按场景分四档（个人 / 客户 / 团队 / 开源）
- `lsp-setup` —— 检测项目语言、装缺失的 language server、确认官方插件已启用
- `plugin-harvest` —— 把踩到的坑沉淀回插件，提案制

### 命令

`/repo-init`、`/repo-audit`、`/lsp-setup`、`/release`

### 脚本

- `bootstrap_repo.sh` —— 幂等地应用治理配置。私有仓库无 Pro 时自动降级为
  本地 pre-push 钩子
- `setup_lsp.sh` —— 语言检测与 server 安装
- `check_update.sh` —— SessionStart 更新检查，每天最多一次，失败静默
