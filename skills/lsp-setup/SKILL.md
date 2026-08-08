---
name: lsp-setup
description: 给当前项目配好语言服务器（LSP），让代码跳转、查引用、类型错误在 Claude Code 里可用。检测项目实际用了哪些语言，装缺失的 language server，确认对应的官方 LSP 插件已启用。当用户说配一下 LSP、代码跳转不好使、找不到定义、装语言服务器、这个项目要装什么开发工具、新项目环境配置、setup 开发环境时使用。也在**新克隆一个仓库、或换了技术栈之后**主动提议使用——LSP 缺失时不会报错，只是安静地降级成纯文本搜索，很容易一直没人发现。
---

# LSP 环境配置

## 为什么值得专门配

没有 LSP 时，`Grep` 找符号靠字符串匹配：改一个函数名，同名的注释、字符串、
另一个模块里的同名方法全会混进来。**它不会报错，只是安静地给出不完整的结果。**

有 LSP 之后，「这个函数被谁调用」「这个类型定义在哪」是精确的。
重构和排查的效率差别很大。

## 分工：插件是声明，server 要自己装

这一点容易搞错，导致「装了插件还是不好使」：

| 层 | 谁负责 | 怎么确认 |
|---|---|---|
| 官方 LSP 插件 | 把某类文件关联到某个 server | `~/.claude/settings.json` 的 `enabledPlugins` |
| language server 二进制 | **需要全局安装** | `command -v <server>` |

**两个都到位才生效。** 插件装了但 server 没装，表现和完全没配一样。

## 做法

跑 `scripts/setup_lsp.sh`。它会：

1. 扫项目文件，判断实际用到哪些语言（按文件数排序，忽略 `node_modules` 等）
2. 对每种语言检查对应 server 在不在
3. 缺的列出来并给出安装命令；加 `--install` 直接装
4. 检查对应的官方插件有没有启用，没有的话给出 `/plugin` 命令

```bash
scripts/setup_lsp.sh              # 只检测和报告
scripts/setup_lsp.sh --install    # 直接装缺失的
```

## 语言与 server 对照

| 语言 | server | 安装 | 官方插件 |
|---|---|---|---|
| TypeScript / JavaScript | `typescript-language-server` | `npm i -g typescript-language-server typescript` | `typescript-lsp` |
| Python | `pyright-langserver` | `npm i -g pyright` | `pyright-lsp` |
| Go | `gopls` | `go install golang.org/x/tools/gopls@latest` | `gopls-lsp` |
| Rust | `rust-analyzer` | `rustup component add rust-analyzer` | `rust-analyzer-lsp` |
| C / C++ | `clangd` | `brew install llvm` / 发行版包管理器 | `clangd-lsp` |
| JSON | `vscode-json-language-server` | `npm i -g vscode-langservers-extracted` | 无官方插件 |
| YAML | `yaml-language-server` | `npm i -g yaml-language-server` | 无官方插件 |
| Bash | `bash-language-server` | `npm i -g bash-language-server` | 无官方插件 |

## 别忽略 JSON / YAML / Bash

主流语言容易想到，配置文件语言容易漏，但它们的错误**更难靠肉眼发现**：

- `.github/workflows/*.yml` —— YAML 缩进错一格，语义完全变，而且要推上去跑一次才知道
- `dependabot.yml`、`.claude-plugin/*.json` —— schema 错了往往是静默失效
- `scripts/*.sh` —— shell 的引号和变量展开是经典错误来源

这三个没有官方 LSP 插件，但装上 server 之后编辑器侧仍然受益，
且 `yaml-language-server` 支持 GitHub Actions 的 schema 校验，
能在写的时候就发现字段名拼错。

## 项目级检查工具

LSP 管的是「编辑时的智能」，和「提交前的检查」是两件事。
一个项目通常还需要：

| 类型 | 作用 | 例子 |
|---|---|---|
| formatter | 统一格式，消除格式争论 | prettier、gofmt、rustfmt、black |
| linter | 抓可疑写法 | eslint、ruff、golangci-lint、clippy |
| type checker | 类型错误 | tsc、mypy、pyright |

**这些要进 CI**，否则只是本地的君子协定。LSP 让你写的时候就看到，
CI 保证没人能绕过。两者不能互相替代。

## 检查现状

```bash
# server 装了没
for s in typescript-language-server pyright-langserver gopls rust-analyzer clangd \
         yaml-language-server bash-language-server vscode-json-language-server; do
  printf '%-32s ' "$s"; command -v "$s" >/dev/null && echo 已装 || echo 缺
done

# 插件启用了没
jq -r '.enabledPlugins | keys[] | select(contains("lsp"))' ~/.claude/settings.json
```

## 启用官方插件

```bash
/plugin install typescript-lsp@claude-plugins-official
```

或直接改 `~/.claude/settings.json` 的 `enabledPlugins`。
改配置文件后需要重启会话才加载。
