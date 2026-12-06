#!/usr/bin/env bash
# program-global-checker 自适应安装脚本 (macOS / Linux / WSL)
#
# 自动解析目标 agent 的 skills 目录并安装。解析优先级（对任意版本自适应）：
#   1) 显式覆盖：--target-dir 或环境变量 CODEX_SKILLS_DIR / DSH_SKILLS_DIR / CLAUDE_SKILLS_DIR
#   2) 配置文件声明：Codex=config.toml 的 skills 路径；DSH=config.json 的 customSkillDirs
#   3) 探测已存在的候选目录（用户级 + 项目级）：已存在的目录即证明「这个版本正在读它」
#   4) 约定默认值
set -u

SKILL_NAME="program-global-checker"
SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENT="all"; ACTION="install"; FORCE=0; LINK=0; TARGET_DIR=""

usage() {
  cat <<'EOF'
用法:
  ./install.sh                       # 检测并安装到所有已检测到的 agent（codex/dsh/claude）
  ./install.sh --agent <codex|dsh|claude>
  ./install.sh --target-dir <path>   # 手动指定 skills 根目录
  ./install.sh --link                # 用符号链接代替复制（git pull 即更新）
  ./install.sh --force               # 覆盖已存在的同名 skill
  ./install.sh --list                # 只打印探测结果，不安装
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --agent) AGENT="${2:-all}"; shift 2 ;;
    --target-dir) TARGET_DIR="$2"; shift 2 ;;
    --link) LINK=1; shift ;;
    --force) FORCE=1; shift ;;
    --list) ACTION="list"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1"; usage; exit 1 ;;
  esac
done

info() { printf '\033[36m[info]\033[0m %s\n' "$*"; }
ok()   { printf '\033[32m[ ok ]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[warn]\033[0m %s\n' "$*"; }

first_existing() { local d; for d in "$@"; do [ -d "$d" ] && { printf '%s' "$d"; return 0; }; done; return 1; }
expand_home()    { printf '%s' "$1" | sed "s#^~/#$HOME/#"; }

# 当前项目根：最近的 .git 祖先（没有则为空）
project_root() {
  local d="$(pwd)"
  while [ -n "$d" ] && [ "$d" != "/" ] && [ "$d" != "." ]; do
    [ -d "$d/.git" ] && { printf '%s' "$d"; return 0; }
    d="$(dirname "$d")"
  done
  return 1
}

# Codex：解析 config.toml 里 skills 相关的路径声明
cfg_skills_path() {
  local cfg="$1" raw p
  [ -f "$cfg" ] || return 1
  raw="$(grep -iE 'skills' "$cfg" | grep -E '=' | head -n1)"
  [ -n "$raw" ] || return 1
  p="$(printf '%s' "$raw" | sed -E 's/^[^=]*=[[:space:]]*//; s/[[:space:]]*(#.*)?$//' | tr -d "\"'")"
  [ -n "$p" ] || return 1
  expand_home "$p"
}

# DSH：解析 config.json 里 customSkillDirs 数组的第一个路径（容忍跨行，跳过键名本身）
dsh_custom_dirs() {
  local dsh_home="${DSH_HOME:-$HOME/.dsh}"
  local cfg="$dsh_home/config.json"
  local p
  [ -f "$cfg" ] || return 1
  p="$(awk '
    /"customSkillDirs"/ {
      f=1
      i = index($0, "[")
      if (i > 0) $0 = substr($0, i+1)
    }
    f {
      while (match($0, /"[^"]+"/)) {
        v = substr($0, RSTART+1, RLENGTH-2)
        if (v != "customSkillDirs") { print v; exit }
        $0 = substr($0, RSTART+RLENGTH)
      }
    }
    f && /\]/ { exit }
  ' "$cfg")"
  [ -n "$p" ] || return 1
  expand_home "$p"
}

# ---------- 各 agent 的 skills 根解析 ----------
codex_dir() {
  if [ -n "${CODEX_SKILLS_DIR:-}" ]; then printf '%s' "$CODEX_SKILLS_DIR"; return 0; fi
  local p pr
  if p="$(cfg_skills_path "$HOME/.codex/config.toml")" && [ -n "$p" ]; then printf '%s' "$p"; return 0; fi
  if p="$(cfg_skills_path "$HOME/.config/codex/config.toml")" && [ -n "$p" ]; then printf '%s' "$p"; return 0; fi
  pr="$(project_root || true)"
  if p="$(first_existing "$HOME/.codex/skills" "$HOME/.config/codex/skills" "$HOME/.local/share/codex/skills" "$HOME/.agents/skills" ${pr:+"$pr/.codex/skills"})"; then printf '%s' "$p"; return 0; fi
  printf '%s' "$HOME/.codex/skills"
}
dsh_dir() {
  if [ -n "${DSH_SKILLS_DIR:-}" ]; then printf '%s' "$DSH_SKILLS_DIR"; return 0; fi
  local dsh_home="${DSH_HOME:-$HOME/.dsh}" p pr
  if p="$(dsh_custom_dirs)" && [ -n "$p" ]; then printf '%s' "$p"; return 0; fi
  pr="$(project_root || true)"
  if p="$(first_existing "$dsh_home/skills" "$HOME/.dsh/skills" "$HOME/.agents/skills" ${pr:+"$pr/.agents/skills"} ${pr:+"$pr/.dsh/skills"})"; then printf '%s' "$p"; return 0; fi
  printf '%s' "$HOME/.agents/skills"
}
claude_dir() {
  if [ -n "${CLAUDE_SKILLS_DIR:-}" ]; then printf '%s' "$CLAUDE_SKILLS_DIR"; return 0; fi
  local p pr
  pr="$(project_root || true)"
  if p="$(first_existing "$HOME/.claude/skills" ${pr:+"$pr/.claude/skills"})"; then printf '%s' "$p"; return 0; fi
  printf '%s' "$HOME/.claude/skills"
}

# ---------- agent 是否「存在」 ----------
codex_present()  { command -v codex  >/dev/null 2>&1 || [ -d "$HOME/.codex" ] || [ -f "$HOME/.codex/config.toml" ]; }
dsh_present()    { command -v dsh    >/dev/null 2>&1 || [ -d "$HOME/.agents" ] || [ -d "$HOME/.dsh" ] || [ -n "${DSH_HOME:-}" ]; }
claude_present() { command -v claude >/dev/null 2>&1 || [ -d "$HOME/.claude" ]; }

codex_version() { command -v codex >/dev/null 2>&1 && codex --version 2>/dev/null || true; }

# ---------- 安装 ----------
install_to() {
  local root="$1"
  local dest="$root/$SKILL_NAME"
  if [ -e "$dest" ] && [ "$FORCE" -ne 1 ]; then warn "已存在，跳过（--force 覆盖）: $dest"; return 0; fi
  rm -rf "$dest"
  if [ "$LINK" -eq 1 ]; then
    if ln -s "$SRC_DIR" "$dest"; then
      ok "已链接: $dest -> $SRC_DIR"
    else
      warn "链接失败: $dest"; return 1
    fi
  else
    if mkdir -p "$dest" && cp -R "$SRC_DIR/SKILL.md" "$SRC_DIR/references" "$SRC_DIR/templates" "$SRC_DIR/examples" "$SRC_DIR/LICENSE" "$SRC_DIR/README.md" "$dest"/; then
      ok "已复制: $dest"
    else
      warn "复制失败: $dest"; return 1
    fi
  fi
}

resolve_targets() {
  if [ -n "$TARGET_DIR" ]; then printf '%s\n' "$TARGET_DIR"; return 0; fi
  case "$AGENT" in
    all)
      if codex_present;  then codex_dir;  fi
      if dsh_present;    then dsh_dir;    fi
      if claude_present; then claude_dir; fi
      ;;
    codex)  codex_dir ;;
    dsh)    dsh_dir ;;
    claude) claude_dir ;;
    *) echo "未知 agent: $AGENT"; exit 1 ;;
  esac
}

# ---------- 主流程 ----------
ROOTS="$(resolve_targets)"
if [ -z "$ROOTS" ]; then
  warn "未检测到任何 agent（codex / dsh / claude）。"
  warn "可用 --target-dir <path> 手动指定 skills 根，或用环境变量 CODEX_SKILLS_DIR 等覆盖。"
  exit 1
fi

if [ "$ACTION" = "list" ]; then
  info "探测结果（不安装）："
  while read -r d; do printf '  - %s\n' "$d"; done <<< "$ROOTS"
  v="$(codex_version)"; [ -n "$v" ] && info "codex 版本: $v"
  exit 0
fi

while read -r d; do install_to "$d" || exit 1; done <<< "$ROOTS"
v="$(codex_version)"; [ -n "$v" ] && info "已检测到 codex: $v"
info "完成。若某平台未识别该 skill，请确认其实际 skills 目录并用 --target-dir 重装。"
