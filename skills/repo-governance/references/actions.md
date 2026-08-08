# GitHub Actions

## 四条硬规则

工作流是**跑在有仓库写权限的环境里的代码**，被攻破的后果和泄漏 token 一样。
下面四条每条都对应真实的攻击面。

### 1. 第三方 action 按 SHA 固定

```yaml
# ❌ tag 可以被移动，等于信任对方永远不作恶
- uses: actions/checkout@v4

# ✅ SHA 不可变
- uses: actions/checkout@08c6903cd8c0fde910a37f88322edcfb5dd907a8 # v5.0.0
```

tag 和分支都是可变引用。上游仓库被攻破、或维护者移动 tag，
你的工作流下次运行就会执行新代码，而你什么都没改。

后面的注释写清对应版本，否则半年后没人知道这串 SHA 是什么。
Dependabot 会自动更新 SHA 并在 PR 里标出版本变化。

### 2. 显式声明 `permissions`

不写 `permissions` 的工作流继承仓库默认值，**通常是全读写**。

```yaml
permissions:
  contents: read          # 顶层给最小值

jobs:
  release:
    permissions:
      contents: write     # 需要的 job 单独提权
```

这是成本最低、收益最大的一条。加两行就把大部分工作流的爆炸半径缩到只读。

### 3. `concurrency` 取消过期运行

```yaml
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
```

连续推三次，前两次的 CI 结果已经没有意义。不加这个就是白烧机器时间，
而且会让「最新一次结果」在一堆过期结果里不好找。

⚠️ **部署类工作流不要开 `cancel-in-progress`** —— 部署到一半被取消
可能留下不一致状态。

### 4. `timeout-minutes`

```yaml
jobs:
  test:
    timeout-minutes: 10
```

默认 360 分钟。一个卡住的 job 能烧六小时。

## 骨架

```yaml
name: CI

on:
  push:
    branches: [main]
  pull_request:

permissions:
  contents: read

concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  ci:
    runs-on: ubuntu-latest
    timeout-minutes: 10
    steps:
      - uses: actions/checkout@08c6903cd8c0fde910a37f88322edcfb5dd907a8 # v5.0.0
      - uses: actions/setup-node@a0853c24544627f65ddf259abe73b1d18a591444 # v5.0.0
        with:
          node-version: 22
          cache: npm
      - run: npm ci
      - run: npm run lint
      - run: npm test
```

## 两个高危模式

**`pull_request_target` 上跑不可信代码。**
这个事件带**写权限和 secrets**，且在基础分支的上下文里运行。
如果它 checkout 了 PR 分支的代码并执行，等于让任何开外部 PR 的人
在你的仓库里跑任意代码。除非非常清楚在做什么，用 `pull_request`。

**把不可信输入插进 shell。**

```yaml
# ❌ PR 标题里写反引号就能执行命令
- run: echo "${{ github.event.pull_request.title }}"

# ✅ 过环境变量
- run: echo "$TITLE"
  env:
    TITLE: ${{ github.event.pull_request.title }}
```

## 必需检查

工作流跑起来之后，在 rulesets 里把它设为合并前必需（多人协作才需要）：

```json
{ "type": "required_status_checks",
  "parameters": {
    "strict_required_status_checks_policy": true,
    "required_status_checks": [{ "context": "ci" }]
  } }
```

`context` 是 **job 名**，不是工作流名。写错了不会报错，
只会永远处于「等待检查」——设完实际开一个 PR 验证一次。

## 常用命令

```bash
gh workflow list
gh run list --workflow=ci.yml --limit 5
gh run watch                    # 跟踪当前运行
gh run view <id> --log-failed   # 只看失败的那段日志
gh secret set NAME              # 设 secret（从 stdin 读，不进 shell 历史）
gh variable set NAME            # 非敏感变量
```
