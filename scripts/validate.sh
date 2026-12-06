#!/usr/bin/env bash
# program-global-checker 完整性校验脚本（用于 CI 与本地自检）
# 校验项：frontmatter 合法性、引用文件存在性、脚本语法、install.ps1 BOM。
set -euo pipefail

cd "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

FAIL=0
ok()  { printf '\033[32m[ ok ]\033[0m %s\n' "$*"; }
bad() { printf '\033[31m[bad ]\033[0m %s\n' "$*"; FAIL=1; }

# 1) frontmatter 合法性
name="$(sed -n 's/^name:[[:space:]]*//p' SKILL.md | head -n1 | tr -d '[:space:]')"
[ -n "$name" ] && ok "frontmatter.name = $name" || bad "frontmatter 缺少 name"
printf '%s' "$name" | grep -qE '^[a-z0-9]+(-[a-z0-9]+)*$' && ok "name 为 kebab-case" || bad "name 非 kebab-case: '$name'"
grep -q '^description:' SKILL.md && ok "frontmatter.description 存在" || bad "frontmatter 缺少 description"

# 2) 引用文件存在性
for f in references/rubric.md references/coverage.md references/report-format.md \
         templates/coverage-matrix.md templates/report-skeleton.md \
         examples/example-inspection.md; do
  [ -f "$f" ] && ok "存在: $f" || bad "缺失: $f"
done
dim_count="$(find references/dimensions -maxdepth 1 -name '*.md' | wc -l | tr -d ' ')"
[ "$dim_count" = "10" ] && ok "维度文件数 = 10" || bad "维度文件数 = $dim_count（应为 10）"

# 3) 脚本语法与编码
bash -n install.sh && ok "install.sh 语法 OK" || bad "install.sh 语法错误"
[ -f install.ps1 ] && ok "存在: install.ps1" || bad "缺失: install.ps1"
if head -c3 install.ps1 | od -An -tx1 | grep -qi 'ef bb bf'; then
  ok "install.ps1 含 UTF-8 BOM"
else
  bad "install.ps1 缺 UTF-8 BOM（Windows PowerShell 5.1 会误读中文）"
fi

if [ "$FAIL" -eq 0 ]; then echo "校验通过"; exit 0; else echo "校验失败"; exit 1; fi
