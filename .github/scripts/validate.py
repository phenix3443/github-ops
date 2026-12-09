#!/usr/bin/env python3
"""github-ops 插件结构校验。CI 与本地共用：python3 .github/scripts/validate.py"""
import json, re, sys, pathlib

ROOT = pathlib.Path(__file__).resolve().parents[2]
errs, warns = [], []

mf = ROOT / ".claude-plugin/plugin.json"
if not mf.exists():
    errs.append(".claude-plugin/plugin.json 缺失")
else:
    m = json.loads(mf.read_text())
    if not re.fullmatch(r"[a-z0-9-]+", m.get("name", "")):
        errs.append(f"plugin name 必须 kebab-case：{m.get('name')!r}")
    if not re.fullmatch(r"\d+\.\d+\.\d+", m.get("version", "")):
        errs.append(f"version 必须 semver：{m.get('version')!r}")

mk = ROOT / ".claude-plugin/marketplace.json"
if not mk.exists():
    errs.append(".claude-plugin/marketplace.json 缺失")
else:
    d = json.loads(mk.read_text())
    if any("version" in p for p in d.get("plugins", [])):
        errs.append("marketplace.json 的条目不要写 version，版本只在 plugin.json")

skills = sorted((ROOT / "skills").glob("*/SKILL.md"))
if not skills:
    errs.append("skills/ 下没有 SKILL.md")

for s in skills:
    d, t = s.parent.name, s.read_text()
    if not t.startswith("---"):
        errs.append(f"{d}: 缺 YAML frontmatter"); continue
    fm = t.split("---", 2)[1]
    mn = re.search(r"^name:\s*(\S+)", fm, re.M)
    md = re.search(r"^description:\s*(.+)", fm, re.M)
    if not mn:
        errs.append(f"{d}: 缺 name")
    elif mn.group(1) != d:
        errs.append(f"{d}: name({mn.group(1)}) 与目录名不一致")
    if not md:
        errs.append(f"{d}: 缺 description")
    elif len(md.group(1)) < 60:
        warns.append(f"{d}: description 偏短（{len(md.group(1))} 字），触发准确率可能不佳")
    if len(t.splitlines()) > 500:
        warns.append(f"{d}: SKILL.md {len(t.splitlines())} 行，超过 500，考虑拆进 references/")

for cmd in sorted((ROOT / "commands").glob("*.md")):
    if not cmd.read_text().startswith("---"):
        errs.append(f"commands/{cmd.name}: 缺 frontmatter")

for sh in sorted((ROOT / "scripts").glob("*.sh")):
    if not (sh.stat().st_mode & 0o111):
        errs.append(f"scripts/{sh.name}: 没有可执行权限")

# 脱敏：插件是通用工具，不能带具体客户或域名
LEAK = re.compile(r"panghuli|newborn|新生文化|\d{6,}@qq\.com")
for f in list(ROOT.rglob("*.md")) + list(ROOT.rglob("*.sh")) + list(ROOT.rglob("*.json")):
    if ".git/" in str(f):
        continue
    shared = False  # 组织 README 模板渲染的 studio-header/support 区块带工作室链接，不在本仓库编辑
    for i, line in enumerate(f.read_text(errors="ignore").splitlines(), 1):
        if "<!-- studio-" in line:
            shared = ":start" in line
            continue
        if LEAK.search(line) and "phenix3443/github-ops" not in line and not shared:
            errs.append(f"{f.relative_to(ROOT)}:{i} 含未脱敏内容：{line.strip()[:60]}")

print(f"技能 {len(skills)} 个：{', '.join(sorted(s.parent.name for s in skills))}")
for w in warns: print(f"  提醒 {w}")
for e in errs: print(f"  错误 {e}")
print("\n✅ 校验通过" if not errs else f"\n❌ {len(errs)} 个错误")
sys.exit(1 if errs else 0)
