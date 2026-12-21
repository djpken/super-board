#!/usr/bin/env bash
# Written for bash 3.2 (stock macOS). The whole script lives in main(), called on
# the last line, so a download cut off halfway through runs nothing.

set -euo pipefail

say()  { printf '%s\n' "$*"; }
die()  { printf '❌ %s\n' "$*" >&2; exit "${2:-1}"; }
have() { command -v "$1" >/dev/null 2>&1; }

usage() {
  cat <<'HELP'
super-board 一行指令安裝程式

  curl -fsSL https://raw.githubusercontent.com/djpken/super-board/main/get.sh | bash
  curl -fsSL https://raw.githubusercontent.com/djpken/super-board/main/get.sh | bash -s -- --protect-main

選項
  --target <dir>        安裝到指定專案（預設為目前目錄）
  --ref <tag|branch>    指定標籤或分支（預設為 main）
  --no-helper-skills    略過 mattpocock/skills 和 cloudflare/security-audit-skill
  -h, --help            顯示說明
其他選項會傳給 install.sh，包括 --no-hooks、--protect-main 和 --hosts=<list>。

環境變數
  SUPER_BOARD_REF       同 --ref，命令列選項優先
  SUPER_BOARD_REPO      GitHub 儲存庫（預設為 djpken/super-board）
  SUPER_BOARD_TARBALL   直接指定壓縮檔網址，支援 file://
HELP
}

# Matt Pocock's skills count as present when the project's skills-lock.json
# lists them, or two of their skills already sit in a skills folder Claude reads.
helper_skills_present() {
  local t="$1" d
  if [ -f "$t/skills-lock.json" ] && grep -q 'mattpocock/skills' "$t/skills-lock.json" 2>/dev/null; then
    return 0
  fi
  for d in "$t/.claude/skills" "${HOME:-/nonexistent}/.claude/skills"; do
    if [ -f "$d/grilling/SKILL.md" ] && [ -f "$d/tdd/SKILL.md" ]; then return 0; fi
  done
  return 1
}

# Cloudflare's security-audit counts as present when skills-lock.json lists it, or its
# SKILL.md already sits in a skills folder Claude reads.
security_audit_present() {
  local t="$1" d
  if [ -f "$t/skills-lock.json" ] && grep -q 'cloudflare/security-audit-skill' "$t/skills-lock.json" 2>/dev/null; then
    return 0
  fi
  for d in "$t/.claude/skills" "$t/.agents/skills" "${HOME:-/nonexistent}/.claude/skills"; do
    [ ! -f "$d/security-audit/SKILL.md" ] || return 0
  done
  return 1
}

main() {
  local target="" ref="${SUPER_BOARD_REF:-}" helpers=1
  local repo="${SUPER_BOARD_REPO:-djpken/super-board}"
  local pass=()

  while [ $# -gt 0 ]; do
    case "$1" in
      --target) [ $# -ge 2 ] || die "--target 需要目錄" 64; target="$2"; shift 2 ;;
      --target=*) target="${1#--target=}"; shift ;;
      --ref) [ $# -ge 2 ] || die "--ref 需要標籤或分支名稱" 64; ref="$2"; shift 2 ;;
      --ref=*) ref="${1#--ref=}"; shift ;;
      --no-helper-skills) helpers=0; shift ;;
      -h|--help) usage; exit 0 ;;
      -*) pass+=("$1"); shift ;;
      *) [ -z "$target" ] || die "只能指定一個目標目錄，收到「$target」和「$1」" 64; target="$1"; shift ;;
    esac
  done
  target="${target:-$PWD}"
  ref="${ref:-main}"

  # --- safety -----------------------------------------------------------
  if [ "$(id -u)" -eq 0 ]; then
    die "請用一般帳號在專案目錄中執行，勿使用 root 或 sudo。" 1
  fi
  [ -d "$target" ] || die "找不到目標目錄「$target」。請先建立目錄，或用 --target 指定現有目錄。" 64
  target="$(cd "$target" && pwd)"

  say "🧩 super-board 安裝程式"
  say "   目標目錄 $target"

  # --- prerequisites ----------------------------------------------------
  local fetch=""
  if have curl && have tar; then fetch="tar"
  elif have git; then fetch="git"
  else die "下載 super-board 需要 curl 和 tar，或 git。請安裝後重試。" 69
  fi
  have python3 || die "找不到 python3。請安裝 Python 3（https://www.python.org/downloads/）後重試。" 69

  # One grouped line: what is here ✓, what is not ✗ (onboard's 🔍 Checks installs it).
  local later="" ok="" t
  for t in curl tar git python3 gh jq node; do
    case "$t" in
      curl|tar) [ "$fetch" = "tar" ] || continue ;;
      git) [ "$fetch" = "git" ] || continue ;;
    esac
    if have "$t" && { [ "$t" != node ] || have npx; }; then ok="${ok:+$ok · }$t"; else later="$later $t"; fi
  done
  say "🔍 檢查必要工具"
  if [ -n "$later" ]; then
    say "   ✓ $ok   ✗$later （onboard 的 🔍 Checks 會安裝缺少的工具）"
  else
    say "   ✓ $ok"
  fi
  case " $later " in *" node "*) helpers=0 ;; esac

  # --- download ---------------------------------------------------------
  local tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t super-board)"
  # shellcheck disable=SC2064
  trap "rm -rf '$tmp'" EXIT INT TERM

  local url="${SUPER_BOARD_TARBALL:-}" label
  if [ -n "$url" ]; then
    fetch="tar"; label="$url"
  elif [ "$fetch" = "tar" ]; then
    url="https://codeload.github.com/$repo/tar.gz/$ref"
    label="$repo@$ref"
  else
    label="$repo@$ref"
  fi

  say "📦 正在下載 $label"
  local src=""
  if [ "$fetch" = "tar" ]; then
    curl -fsSL "$url" -o "$tmp/pack.tgz" || die "下載失敗，請確認版本名稱和網路連線。網址為 $url" 1
    mkdir -p "$tmp/x"
    tar -xzf "$tmp/pack.tgz" -C "$tmp/x" || die "無法解開壓縮檔 $url" 1
    if [ -f "$tmp/x/install.sh" ]; then src="$tmp/x"
    else
      local d
      for d in "$tmp"/x/*/; do
        if [ -f "${d}install.sh" ]; then src="${d%/}"; break; fi
      done
    fi
  else
    git clone -q --depth 1 --branch "$ref" "https://github.com/$repo.git" "$tmp/x" || die "無法透過 git clone 下載 $label。" 1
    src="$tmp/x"
  fi
  [ -n "$src" ] && [ -f "$src/install.sh" ] || die "根目錄找不到 install.sh，請確認「$label」是 super-board。" 1
  local version="?"
  [ -f "$src/VERSION" ] && version="$(tr -d '[:space:]' < "$src/VERSION")"

  # --- install ----------------------------------------------------------
  # Quiet mode: install.sh prints only its "🔧 正在安裝" group; the summary is ours.
  SUPER_BOARD_QUIET_NEXT=1 bash "$src/install.sh" ${pass[@]+"${pass[@]}"} "$target" || die "install.sh 發生上述錯誤後已停止，後續步驟未執行。" 1

  # --- helper skills ----------------------------------------------------
  local helper_note
  if [ "$helpers" -eq 0 ]; then
    case " $later " in
      *" node "*) helper_note="已略過，🔍 Checks 會補裝" ;;
      *) helper_note="已略過（--no-helper-skills）" ;;
    esac
  elif helper_skills_present "$target"; then
    helper_note="先前已安裝"
  else
    # stdin is this script when piped into bash, so give npx nothing to read. npx's
    # own chatter goes to a log so the summary stays grouped.
    if (cd "$target" && npx -y skills@latest add mattpocock/skills --skill '*' -a claude-code -y </dev/null >"$tmp/npx.log" 2>&1); then
      helper_note="安裝完成"
    else
      helper_note="安裝失敗，🔍 Checks 會重試。也可執行 npx skills@latest add mattpocock/skills"
    fi
  fi

  # --- security-audit (Cloudflare, standalone, run on demand) ------------
  local audit_note
  if [ "$helpers" -eq 0 ]; then
    case " $later " in
      *" node "*) audit_note="已略過，🔍 Checks 會補裝" ;;
      *) audit_note="已略過（--no-helper-skills）" ;;
    esac
  elif security_audit_present "$target"; then
    audit_note="先前已安裝"
  elif (cd "$target" && npx -y skills@latest add cloudflare/security-audit-skill --skill security-audit -a claude-code -y </dev/null >"$tmp/npx-audit.log" 2>&1); then
    audit_note="安裝完成"
  else
    audit_note="安裝失敗，🔍 Checks 會重試。也可執行 npx skills@latest add cloudflare/security-audit-skill --skill security-audit"
  fi

  # --- summary ----------------------------------------------------------
  say "🧠 輔助技能：$helper_note"
  say "🔒 security-audit：$audit_note"
  say "🎉 super-board $version 安裝完成"
  say "👉 下一步請在此目錄開啟 Claude Code，執行 /super-board onboard"
}

main "$@"
