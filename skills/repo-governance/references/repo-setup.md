# 建仓与仓库配置

## 建仓前的四个决定

这四件事**改起来都有代价**，建之前定好：

### 1. 建在哪个账号下

| 选择 | 什么时候 |
|---|---|
| 个人名下 | 纯个人项目，不打算长期维护 |
| 自己的组织下 | 有品牌意义、可能有协作者、要用组织级配置 |
| 客户组织下 | 客户要求代码归属他们 —— **这是最省事的归属方案** |

**倾向于组织。** 个人名下的仓库转移到组织是有摩擦的（要改 remote、
CI secrets 重配、外部引用失效），而反向几乎不需要。

组织还带来一个实际好处：`.github` 仓库可以放组织级默认文件，
新建仓库自动继承 CONTRIBUTING、issue 模板等，不用每个仓库复制一遍。

### 2. 命名

- 全小写，连字符分词：`client-survey`，不是 `ClientSurvey` 或 `client_survey`
- **名字要说清它是什么**，不要带自己的工作流前缀。
  `solo-dev-ask` 这种名字里，`solo-dev` 是作者的流程，`ask` 没说清是问卷 ——
  对读者零信息量
- 不要放版本号或年份

### 3. 可见性

私有起步永远是安全的：public → private 会丢 star 和 fork，
private → public 只需要**先确认历史里没有密钥**（见 `security.md`）。

### 4. 默认分支与分支策略

`main`。单人项目直接在 main 上开发也可以，但**要开 rulesets 防误操作**（见下）。

多人或有 CI 时用短生命周期分支：`<type>/<短描述>`，
type 取自 Conventional Commits（`feat` `fix` `chore` `refactor` `docs` `test`）。
一个分支一个逻辑变更，合完即删。

## 建仓命令

```bash
# 从模板建（推荐：把每次都一样的东西固化进模板仓库）
gh repo create <org>/<name> --template <org>/<template> --private --clone

# 从零建
gh repo create <org>/<name> --private --clone \
  --description "一句话说明"

# 基础设置：合并后自动删分支、只允许 squash
gh repo edit <org>/<name> \
  --delete-branch-on-merge \
  --enable-squash-merge \
  --enable-merge-commit=false \
  --enable-rebase-merge=false
```

**为什么只留 squash**：一个 PR 一个 commit，main 的历史等于变更历史，
`git log` 直接可读。保留 merge commit 会让 main 上混进开发过程中的
「fix typo」「wip」，把历史变成噪音。

例外：如果用 Conventional Commits 驱动自动发版，每个 commit 都有语义，
那么 rebase merge 更合适 —— squash 会把多个语义 commit 压成一个。

## Rulesets（取代分支保护规则）

**GitHub 已用 rulesets 取代 classic branch protection。** 优势：
可叠加多条、任何有读权限的人都能看到规则、能管 commit 元数据、
可以停用而不删除。新项目直接用 rulesets。

> ⚠️ **私有仓库的 rulesets 需要付费套餐，而且个人和组织分别计算。**
>
> | 仓库 | 需要 | 说明 |
> |---|---|---|
> | 任意公开仓库 | 免费 | |
> | **个人**私有仓库 | 个人 **Pro** | |
> | **组织**私有仓库 | 组织 **Team** | **个人 Pro 不覆盖组织仓库** |
>
> 这一条容易误判：升级了个人 Pro 之后，个人名下的私有仓库能建 ruleset，
> 但组织名下的仍然返回
> `403 Upgrade to GitHub Pro or make this repository public`。
> 两者是独立计费的。2026-08-08 在两类仓库上分别实测确认。
>
> 拿不到 ruleset 时的替代方案是本地 `pre-push` 钩子
> （`bootstrap_repo.sh` 会自动降级安装）。它挡不住别人、也能被 `--no-verify` 绕过 ——
> 但它防的本来就是自己手滑，不是防人。实测能拦住对默认分支的 force push 和删除。

单人项目最小配置（防自己误操作）：

```bash
cat > /tmp/ruleset.json <<'EOF'
{
  "name": "main protection",
  "target": "branch",
  "enforcement": "active",
  "conditions": { "ref_name": { "include": ["~DEFAULT_BRANCH"], "exclude": [] } },
  "rules": [
    { "type": "deletion" },
    { "type": "non_fast_forward" }
  ]
}
EOF
gh api repos/<org>/<repo>/rulesets --method POST --input /tmp/ruleset.json
```

`deletion` 防删分支，`non_fast_forward` 防 force push。
这两条对单人项目就够了 —— 它们防的是手滑，不是防人。

多人协作时追加：

```json
{ "type": "pull_request",
  "parameters": {
    "required_approving_review_count": 1,
    "dismiss_stale_reviews_on_push": true,
    "require_last_push_approval": false
  } },
{ "type": "required_status_checks",
  "parameters": {
    "strict_required_status_checks_policy": true,
    "required_status_checks": [{ "context": "ci" }]
  } }
```

⚠️ **单人项目不要加 `pull_request` 规则**，否则自己也没法直接推 main，
每个改动都要开 PR 自己批 —— 这是典型的过度设计。

查看现有规则：

```bash
gh api repos/<org>/<repo>/rulesets
gh api repos/<org>/<repo>/rules/branches/main   # 某分支实际生效的规则
```

## CODEOWNERS

`.github/CODEOWNERS`。作用是**自动请求评审**，多人协作才有意义。

```
# 默认所有者
*                   @username

# 按路径
/docs/              @docs-person
/.github/workflows/ @infra-person
```

单人仓库不需要这个文件。

## .gitignore 与密钥

建仓时就配好，**密钥规则必须在第一次提交之前生效** ——
已经提交过的内容改规则不会追溯清理历史。

```bash
gh repo create ... --gitignore Node    # 建仓时选模板
```

额外必加的：本地环境变量文件（`.env*`、`.dev.vars*`）、
平台缓存目录（`.vercel`、`.wrangler`）、编辑器目录。

**凭据管理**：入库的应该是**引用**不是密文。
`.envrc` 里写 `export TOKEN=$(pass show project/token)` 可以入库；
密文入库（SOPS 之类）只适合自有项目，客户项目不要这么干。

## 组织级默认文件

公开仓库 `<org>/.github` 里的文件会成为该组织下所有仓库的默认值：

```
.github/                       ← 这是仓库名
├── profile/README.md          # 组织主页展示
├── CONTRIBUTING.md            # 所有仓库的默认贡献指南
├── SECURITY.md
└── .github/ISSUE_TEMPLATE/    # 默认 issue 模板
```

⚠️ 两个坑：

1. **这个仓库必须是 public**，私有的不生效
2. **覆盖是整目录级的**：某个仓库只要有自己的 `.github/ISSUE_TEMPLATE/`
   （哪怕只有一个文件），组织默认目录**整个**不生效，不是逐文件合并

## 建仓后的检查清单

```bash
gh repo view <org>/<repo> --json name,visibility,defaultBranchRef,deleteBranchOnMerge
gh api repos/<org>/<repo>/rulesets --jq '.[].name'
gh api repos/<org>/<repo>/vulnerability-alerts   # 204 = 已开启
```

对照：

- [ ] 可见性正确
- [ ] 默认分支 `main`
- [ ] 合并后自动删分支
- [ ] rulesets 至少防了 force push 和删分支
- [ ] `.gitignore` 覆盖了本地凭据文件
- [ ] Dependabot alerts 已开（见 `security.md`）
- [ ] README 至少说清「这是什么」
