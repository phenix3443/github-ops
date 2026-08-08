---
description: 发一个版本：定版本号、更新 CHANGELOG、打 tag、创建 release
---

按 `skills/repo-governance/references/releases.md` 发版。

顺序不能乱：

1. **先定版本号**。看 `git log <上个 tag>..HEAD`，按 Conventional Commits
   判断 MAJOR / MINOR / PATCH。判断 MAJOR 的唯一标准是
   **使用者要不要改代码**，不是改动大小
2. 更新 `CHANGELOG.md`。**破坏性变更必须显式标出并写迁移方法**
3. 同步版本号到该在的地方（`package.json` / `plugin.json` / …）
4. 提交 → 打附注 tag → push
5. `gh release create <tag> --generate-notes` 或用 CHANGELOG 片段

发布前确认 CI 全绿。**已推送的 tag 不要移动** ——
发错了就发一个新的 patch 版本。

$ARGUMENTS
