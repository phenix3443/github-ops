#!/usr/bin/env bash
# 把一套基础治理配置幂等地应用到一个已存在的 GitHub 仓库。
#
# 幂等：可以重复跑。已经对的不动，缺的补上。
# 只做「每个仓库都该有」的部分；issue 模板、label 这类要按场景取舍的，
# 用 --with-templates / --with-labels 显式开启。
#
# 用法：
#   bootstrap_repo.sh <owner/repo> [--with-labels] [--with-templates] [--dry-run]
#
# 需要：gh（已登录）、jq

set -euo pipefail

REPO="${1:-}"
[[ -z "$REPO" ]] && { echo "用法: $0 <owner/repo> [--with-labels] [--with-templates] [--dry-run]"; exit 1; }
shift

WITH_LABELS=0; WITH_TEMPLATES=0; DRY=0
for a in "$@"; do
  case "$a" in
    --with-labels)    WITH_LABELS=1 ;;
    --with-templates) WITH_TEMPLATES=1 ;;
    --dry-run)        DRY=1 ;;
    *) echo "未知参数: $a"; exit 1 ;;
  esac
done

ASSETS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../skills/repo-governance/assets" && pwd)"
run() { if [[ $DRY -eq 1 ]]; then echo "  [dry-run] $*"; else "$@"; fi; }

ok()   { printf '  ✓ %s\n' "$1"; }
skip() { printf '  · %s\n' "$1"; }

# 免费私有仓库拿不到 rulesets，用本地钩子挡住最常见的两种手滑。
# 挡不住别人，也挡不住 --no-verify —— 但它防的本来就是手滑，不是防人。
install_prepush_hook() {
  if [[ ! -d .git ]]; then
    echo "  ! 当前目录不是 git 仓库，无法安装 pre-push 钩子"
    echo "    请在仓库根目录重跑，或手动升级套餐"
    return
  fi
  if [[ -e .git/hooks/pre-push ]]; then
    skip "pre-push 钩子已存在，未覆盖"
    return
  fi
  cat > .git/hooks/pre-push <<'HOOK'
#!/usr/bin/env bash
# 免费私有仓库没有 rulesets，用这个挡住对默认分支的 force push 和删除。
# 确实需要时用 git push --no-verify 绕过。
default=$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null | sed 's|origin/||')
default=${default:-main}
while read -r _local_ref local_sha remote_ref _remote_sha; do
  [[ "$remote_ref" != "refs/heads/$default" ]] && continue
  if [[ "$local_sha" == 0000000000000000000000000000000000000000 ]]; then
    echo "拒绝：不要删除默认分支 $default" >&2; exit 1
  fi
  if [[ "$*" == *--force* ]] || ! git merge-base --is-ancestor "$_remote_sha" "$local_sha" 2>/dev/null; then
    echo "拒绝：对 $default 的非快进推送。确实需要请加 --no-verify" >&2; exit 1
  fi
done
exit 0
HOOK
  chmod +x .git/hooks/pre-push
  ok "已降级为本地 pre-push 钩子（防删默认分支、防 force push）"
}


echo "仓库: $REPO"
gh repo view "$REPO" --json nameWithOwner -q .nameWithOwner >/dev/null

# ── 合并策略 ────────────────────────────────────────
# 只留 squash：一个 PR 一个 commit，main 的历史就是变更历史。
echo "合并策略"
current=$(gh repo view "$REPO" --json deleteBranchOnMerge,squashMergeAllowed,mergeCommitAllowed,rebaseMergeAllowed)
if [[ $(jq -r '.deleteBranchOnMerge and .squashMergeAllowed and (.mergeCommitAllowed|not) and (.rebaseMergeAllowed|not)' <<<"$current") == "true" ]]; then
  skip "已是 squash-only + 合并后删分支"
else
  run gh repo edit "$REPO" \
    --delete-branch-on-merge \
    --enable-squash-merge \
    --enable-merge-commit=false \
    --enable-rebase-merge=false
  ok "squash-only + 合并后删分支"
fi

# ── 安全 ────────────────────────────────────────────
# 两条对任何仓库都免费、都该开。
echo "安全"
if gh api "repos/$REPO/vulnerability-alerts" --silent 2>/dev/null; then
  skip "Dependabot alerts 已开"
else
  run gh api "repos/$REPO/vulnerability-alerts" -X PUT --silent
  ok "Dependabot alerts"
fi
run gh api "repos/$REPO/automated-security-fixes" -X PUT --silent 2>/dev/null || true
ok "Dependabot 安全更新"

# ── Ruleset ─────────────────────────────────────────
# 只防手滑（删分支、force push），不加 PR 审批 —— 单人仓库加了会把自己锁在外面。
#
# ⚠️ 私有仓库用 rulesets 需要付费套餐，个人与组织独立计费：
#    公开仓库免费 / 个人私有需 Pro / 组织私有需 Team。
#    个人 Pro 不覆盖组织仓库 —— 拿不到时降级为本地 pre-push 钩子。
echo "默认分支保护"
if gh api "repos/$REPO/rulesets" --jq '.[].name' 2>/dev/null | grep -qx "main protection"; then
  skip "ruleset「main protection」已存在"
else
  tmp=$(mktemp)
  cat > "$tmp" <<'JSON'
{
  "name": "main protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [{ "type": "deletion" }, { "type": "non_fast_forward" }]
}
JSON
  if [[ $DRY -eq 1 ]]; then
    echo "  [dry-run] gh api repos/$REPO/rulesets --method POST --input <ruleset>"
  elif err=$(gh api "repos/$REPO/rulesets" --method POST --input "$tmp" --silent 2>&1); then
    ok "ruleset：禁止删除默认分支、禁止 force push"
  elif grep -q "Upgrade to GitHub Pro" <<<"$err"; then
    if [[ "$REPO" == */* && "$(gh api "repos/$REPO" --jq .owner.type 2>/dev/null)" == "Organization" ]]; then
      echo "  ! 组织私有仓库的 rulesets 需要组织 Team 套餐（个人 Pro 不覆盖组织）"
    else
      echo "  ! 私有仓库的 rulesets 需要 GitHub Pro"
    fi
    install_prepush_hook
  else
    echo "  ! ruleset 创建失败：$err"
  fi
  rm -f "$tmp"
fi

# ── Label ───────────────────────────────────────────
if [[ $WITH_LABELS -eq 1 ]]; then
  echo "Label"
  # GitHub 默认那批对私有项目基本无意义
  for l in duplicate invalid wontfix "help wanted" "good first issue" question; do
    run gh label delete "$l" --repo "$REPO" --yes 2>/dev/null || true
  done
  jq -c '.[]' "$ASSETS/labels.json" | while read -r l; do
    n=$(jq -r .name <<<"$l"); c=$(jq -r .color <<<"$l"); d=$(jq -r .description <<<"$l")
    run gh label create "$n" --repo "$REPO" --color "$c" --description "$d" --force >/dev/null
  done
  ok "已导入 $(jq length "$ASSETS/labels.json") 个 label"
else
  skip "跳过 label（--with-labels 开启）"
fi

# ── Issue / PR 模板 ─────────────────────────────────
# 写进当前工作树，不直接提交 —— 让使用者先看一眼再决定。
if [[ $WITH_TEMPLATES -eq 1 ]]; then
  echo "Issue / PR 模板"
  if [[ ! -d .git ]]; then
    echo "  ! 当前目录不是 git 仓库，跳过。请在仓库根目录运行。"
  else
    run mkdir -p .github/ISSUE_TEMPLATE
    for f in bug.yml feature.yml config.yml; do
      if [[ -e ".github/ISSUE_TEMPLATE/$f" ]]; then
        skip ".github/ISSUE_TEMPLATE/$f 已存在，未覆盖"
      else
        run cp "$ASSETS/issue-forms/$f" ".github/ISSUE_TEMPLATE/$f"
        ok ".github/ISSUE_TEMPLATE/$f"
      fi
    done
    if [[ -e .github/pull_request_template.md ]]; then
      skip ".github/pull_request_template.md 已存在，未覆盖"
    else
      run cp "$ASSETS/pull_request_template.md" .github/pull_request_template.md
      ok ".github/pull_request_template.md"
    fi
    echo "  ! config.yml 里的 OWNER/REPO 需要替换成实际值"
    echo "  ! 模板已写入工作树，未提交 —— 看过之后自己 commit"
  fi
else
  skip "跳过模板（--with-templates 开启）"
fi

echo
echo "完成。建议再确认："
echo "  gh repo view $REPO --json visibility,defaultBranchRef"
echo "  gh api repos/$REPO/rulesets --jq '.[].name'"
