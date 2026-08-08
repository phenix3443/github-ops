#!/usr/bin/env bash
# 检测当前项目用到的语言，检查对应 language server 是否安装。
#
#   setup_lsp.sh             只检测并报告
#   setup_lsp.sh --install   直接安装缺失的 server
#
# 官方 LSP 插件只是「文件类型 → server」的声明，server 本身要全局安装。
# 两者缺一，表现都和完全没配一样 —— 而且不会报错，只是安静降级。

set -uo pipefail

INSTALL=0
[[ "${1:-}" == "--install" ]] && INSTALL=1

SETTINGS="$HOME/.claude/settings.json"
missing=()

# 语言 : 探测用的 glob : server 命令 : 安装命令 : 官方插件名（无则留空）
LANGS=(
  "TypeScript/JS|ts,tsx,js,jsx,mjs,cjs|typescript-language-server|npm install -g typescript-language-server typescript|typescript-lsp"
  "Python|py|pyright-langserver|npm install -g pyright|pyright-lsp"
  "Go|go|gopls|go install golang.org/x/tools/gopls@latest|gopls-lsp"
  "Rust|rs|rust-analyzer|rustup component add rust-analyzer|rust-analyzer-lsp"
  "C/C++|c,h,cc,cpp,hpp|clangd|brew install llvm|clangd-lsp"
  "JSON|json|vscode-json-language-server|npm install -g vscode-langservers-extracted|"
  "YAML|yml,yaml|yaml-language-server|npm install -g yaml-language-server|"
  "Bash|sh,bash|bash-language-server|npm install -g bash-language-server|"
)

# 统计某组扩展名在项目里的文件数，排除依赖和构建产物目录
count_files() {
  local exts="$1" total=0
  IFS=',' read -ra arr <<< "$exts"
  for e in "${arr[@]}"; do
    local n
    n=$(find . \
      \( -path ./node_modules -o -path ./.git -o -path ./dist -o -path ./build \
         -o -path ./target -o -path ./vendor -o -path ./.next -o -path ./venv \
         -o -path ./.venv -o -path './*/node_modules' \) -prune -o \
      -type f -name "*.${e}" -print 2>/dev/null | head -500 | wc -l | tr -d ' ')
    total=$((total + n))
  done
  echo "$total"
}

plugin_enabled() {
  [[ -f "$SETTINGS" ]] || return 1
  jq -e --arg p "$1" '.enabledPlugins | keys[] | select(startswith($p))' "$SETTINGS" >/dev/null 2>&1
}

printf '项目：%s\n\n' "$(basename "$PWD")"
printf '%-16s %6s  %-10s %s\n' 语言 文件数 server 插件
printf '%s\n' "----------------------------------------------------------------"

for entry in "${LANGS[@]}"; do
  IFS='|' read -r name exts server install plugin <<< "$entry"
  n=$(count_files "$exts")
  [[ "$n" -eq 0 ]] && continue

  if command -v "$server" >/dev/null 2>&1; then
    sstat="已装"
  else
    sstat="缺"
    missing+=("$name|$server|$install")
  fi

  if [[ -z "$plugin" ]]; then
    pstat="无官方插件"
  elif plugin_enabled "$plugin"; then
    pstat="已启用"
  else
    pstat="未启用 → /plugin install ${plugin}@claude-plugins-official"
  fi

  printf '%-16s %6s  %-10s %s\n' "$name" "$n" "$sstat" "$pstat"
done

if [[ ${#missing[@]} -eq 0 ]]; then
  printf '\n所有用到的语言都已配好 server。\n'
  exit 0
fi

printf '\n缺失 %d 个：\n' "${#missing[@]}"
for m in "${missing[@]}"; do
  IFS='|' read -r name server install <<< "$m"
  printf '  %-16s %s\n' "$name" "$install"
done

if [[ $INSTALL -eq 0 ]]; then
  printf '\n加 --install 直接安装。\n'
  exit 0
fi

printf '\n开始安装\n'
for m in "${missing[@]}"; do
  IFS='|' read -r name server install <<< "$m"
  printf '  %s ... ' "$name"
  if eval "$install" >/tmp/lsp-install.log 2>&1; then
    printf '完成\n'
  else
    printf '失败（见 /tmp/lsp-install.log）\n'
  fi
done

printf '\n复查：\n'
for m in "${missing[@]}"; do
  IFS='|' read -r name server install <<< "$m"
  printf '  %-32s ' "$server"
  command -v "$server" >/dev/null && echo 已装 || echo 仍缺
done
