# 安全策略

## 支持的版本

仅最新的 minor 版本接受安全修复。

## 报告漏洞

请通过 GitHub 的 [私密漏洞报告](https://github.com/phenix3443/github-ops/security/advisories/new)
提交，不要公开创建 issue。

预期在 7 日内回应。

## 范围

本插件会执行 shell 脚本并调用 GitHub API。以下属于安全问题：

- 脚本中的命令注入
- 凭据泄漏至日志、输出或提交内容
- 权限提升超出所需范围

以下不属于：

- 使用者主动提供的错误参数导致的行为
- GitHub API 自身的行为变更
