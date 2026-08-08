#!/usr/bin/env bash
# SessionStart 钩子：检查 github-ops 有没有新版本。
#
# 三条设计约束，都是为了「不烦人」——
# 一个每次开会话都刷一行的提示，两天就会被无视，那它就等于不存在：
#
#   1. 每天最多查一次（缓存在 ~/.cache/github-ops/）
#   2. 网络失败、超时、gh 未登录 —— 一律静默退出，绝不打断会话
#   3. 只有真的有新版才输出；已是最新则完全不出声
#
# 输出走 hookSpecificOutput.additionalContext，让模型知道并转告用户，
# 而不是直接往终端打字。
#
# ⚠️ 未加引号的 heredoc 里，变量后面紧跟中文标点必须写成 ${var} ——
# 「$local_v，」会让 bash 把多字节标点的字节当成变量名的一部分，
# 报 unbound variable。这个错只在含中文的输出里出现，很难一眼看出来。

set -uo pipefail

PLUGIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANIFEST="$PLUGIN_DIR/.claude-plugin/plugin.json"
CACHE_DIR="$HOME/.cache/github-ops"
STAMP="$CACHE_DIR/last-check"
REPO="phenix3443/github-ops"

quiet_exit() { exit 0; }

[[ -f "$MANIFEST" ]] || quiet_exit
command -v gh >/dev/null 2>&1 || quiet_exit
command -v jq >/dev/null 2>&1 || quiet_exit

mkdir -p "$CACHE_DIR" 2>/dev/null || quiet_exit

# 一天一次就够。版本更新不是需要实时感知的事。
if [[ -f "$STAMP" ]]; then
  last=$(cat "$STAMP" 2>/dev/null || echo 0)
  now=$(date +%s)
  (( now - last < 86400 )) && quiet_exit
fi
date +%s > "$STAMP" 2>/dev/null || true

local_v=$(jq -r '.version // empty' "$MANIFEST" 2>/dev/null) || quiet_exit
[[ -z "$local_v" ]] && quiet_exit

# 超时短一点：卡住会拖慢会话启动，而这条信息并不紧急
remote_v=$(timeout 5 gh api "repos/$REPO/releases/latest" --jq '.tag_name' 2>/dev/null | sed 's/^v//') || quiet_exit
[[ -z "$remote_v" || "$remote_v" == "null" ]] && quiet_exit

# 纯字符串比较不可靠（0.10.0 < 0.9.0），按 semver 三段比
newer() {
  local a b
  IFS=. read -r -a a <<< "$1"
  IFS=. read -r -a b <<< "$2"
  for i in 0 1 2; do
    local x=${a[i]:-0} y=${b[i]:-0}
    (( x > y )) && return 0
    (( x < y )) && return 1
  done
  return 1
}

if newer "$remote_v" "$local_v"; then
  cat <<JSON
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "github-ops 插件有新版本：本地 ${local_v}，最新 ${remote_v}。在合适的时机（不要打断用户当前任务）告诉用户可以用 /plugin update github-ops 更新，更新内容见 https://github.com/${REPO}/releases/tag/v${remote_v}"
  }
}
JSON
fi

exit 0
