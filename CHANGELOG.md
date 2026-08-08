# 变更记录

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
