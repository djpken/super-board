# Sourced by test-install.sh with INSTALL, fail and decoy helpers.
# 13 — shared layout: the files live once under .agents/; .claude/ reaches them through
#      links. No .codex/ or .opencode/ unless that host is configured, detected or asked for.
resolves() { # <target> <host> — host paths reach the .agents/ copy
  for p in skills/super-board/SKILL.md skills/git-sync/SKILL.md bin/super-board-host.sh workflows/super-board-wave.js; do
    [ "$1/.$2/$p" -ef "$1/.agents/$p" ] || fail "$2: $p does not resolve to .agents/$p"
  done
}
T=$(mktemp -d)
OUT=$("$INSTALL" "$T" 2>&1)
[ -d "$T/.agents/skills/super-board" ] && [ ! -L "$T/.agents/skills/super-board" ] || fail "fresh: .agents/skills/super-board should be a real directory"
[ -f "$T/.agents/bin/super-board-host.sh" ] && [ ! -L "$T/.agents/bin/super-board-host.sh" ] || fail "fresh: .agents/bin should hold real files"
[ -x "$T/.agents/bin/super-board-run.sh" ] || fail "fresh: .agents/bin scripts must be executable"
resolves "$T" claude
[ -L "$T/.claude/skills/super-board" ] || fail "fresh: .claude/skills/super-board should be a link"
[ "$(readlink "$T/.claude/skills/super-board")" = "../../.agents/skills/super-board" ] || fail "fresh: links must be relative, got $(readlink "$T/.claude/skills/super-board")"
[ "$T/.claude/hooks/guard-secrets.py" -ef "$T/.agents/hooks/guard-secrets.py" ] || fail "fresh: hooks should resolve to .agents/hooks"
[ ! -e "$T/.codex" ] && [ ! -e "$T/.opencode" ] || fail "fresh: no host was asked for, yet .codex/ or .opencode/ appeared"
echo "$OUT" | grep -q "✓ 技能、腳本與工作流程 → .agents/ (連結來源為 .claude)" || fail "fresh: grouped line should name .agents/ and the hosts, got: $OUT"
rm -rf "$T"

# 14 — --hosts adds hosts (claude is always kept); both flag forms; unknown names refused.
T=$(mktemp -d)
"$INSTALL" --no-hooks --hosts codex,opencode "$T" >/dev/null 2>&1 || fail "--hosts codex,opencode failed"
for h in claude codex opencode; do resolves "$T" "$h"; done
rm -rf "$T"
T=$(mktemp -d)
"$INSTALL" --no-hooks --hosts=opencode "$T" >/dev/null 2>&1 || fail "--hosts=opencode failed"
resolves "$T" opencode; resolves "$T" claude
[ ! -e "$T/.codex" ] || fail "--hosts=opencode must not create .codex/"
rm -rf "$T"
T=$(mktemp -d)
if OUT=$("$INSTALL" --hosts claude,cursor "$T" 2>&1); then fail "an unknown host should be refused"; fi
echo "$OUT" | grep -q "未知的主機類型 cursor" || fail "unknown host should be named, got: $OUT"
[ ! -e "$T/.agents" ] || fail "a refused --hosts must install nothing"
rm -rf "$T"

# 15 — detection: an existing .codex/ or .opencode/ folder, a config "host" key, or a Codex shell.
T=$(mktemp -d); mkdir -p "$T/.codex"
"$INSTALL" --no-hooks "$T" >/dev/null 2>&1; resolves "$T" codex
[ ! -e "$T/.opencode" ] || fail "detection: .codex/ alone must not add .opencode/"
rm -rf "$T"
T=$(mktemp -d); mkdir -p "$T/.claude/super-board/configs"
echo '{"host": "opencode"}' > "$T/.claude/super-board/configs/app.json"
"$INSTALL" --no-hooks "$T" >/dev/null 2>&1; resolves "$T" opencode
rm -rf "$T"
T=$(mktemp -d)
CODEX_THREAD_ID=t1 "$INSTALL" --no-hooks "$T" >/dev/null 2>&1; resolves "$T" codex
rm -rf "$T"

# 16 — upgrade a real-directory .claude/ install: every path it had still resolves, super-board's
#      own entries become links, anything that is not super-board's stays exactly as it was.
T=$(mktemp -d)
mkdir -p "$T/.claude/skills/super-board" "$T/.claude/skills/super-qa" "$T/.claude/skills/other-skill" \
         "$T/.claude/bin" "$T/.claude/workflows" "$T/.claude/hooks"
echo "1.8.2" > "$T/.claude/skills/super-board/VERSION"; echo old > "$T/.claude/skills/super-board/SKILL.md"
echo old > "$T/.claude/skills/super-board/stale-file.md"
echo mine > "$T/.claude/skills/other-skill/SKILL.md"
echo old > "$T/.claude/bin/super-board-run.sh"; echo mine > "$T/.claude/bin/mine.sh"
echo old > "$T/.claude/workflows/super-board-wave.js"; echo mine > "$T/.claude/hooks/my-hook.py"
echo old > "$T/.claude/hooks/guard-secrets.py"
"$INSTALL" "$T" >/dev/null 2>&1 || fail "upgrade from a real-directory install failed"
resolves "$T" claude
for p in skills/super-board skills/super-qa bin/super-board-run.sh workflows/super-board-wave.js hooks/guard-secrets.py; do
  [ -L "$T/.claude/$p" ] || fail "upgrade: .claude/$p should now be a link into .agents/"
done
[ ! -e "$T/.agents/skills/super-board/stale-file.md" ] || fail "upgrade: stale files must not carry over"
[ "$(cat "$T/.claude/skills/other-skill/SKILL.md")" = mine ] && [ ! -L "$T/.claude/skills/other-skill" ] || fail "upgrade: other-skill was touched"
[ "$(cat "$T/.claude/bin/mine.sh")" = mine ] && [ "$(cat "$T/.claude/hooks/my-hook.py")" = mine ] || fail "upgrade: user bin/hooks were touched"
[ ! -e "$T/.agents/skills/other-skill" ] || fail "upgrade: other-skill must not move into .agents/"
jq -e '.from == "1.8.2"' "$T/.claude/super-board/upgrade.json" >/dev/null || fail "upgrade: upgrade.json not recorded"
rm -rf "$T"

# 17 — a second run changes nothing (tree, link targets, file contents).
snapshot() { python3 - "$1" <<'PY'
import hashlib, os, sys
root = sys.argv[1]
for d, dirs, files in sorted(os.walk(root)):
    for n in sorted(dirs + files):
        p = os.path.join(d, n); r = os.path.relpath(p, root)
        if os.path.islink(p): print("L", r, os.readlink(p))
        elif os.path.isfile(p): print("F", r, hashlib.sha256(open(p, "rb").read()).hexdigest())
        else: print("D", r)
PY
}
T=$(mktemp -d)
"$INSTALL" --hosts codex "$T" >/dev/null 2>&1
BEFORE=$(snapshot "$T")
"$INSTALL" --hosts codex "$T" >/dev/null 2>&1
[ "$(snapshot "$T")" = "$BEFORE" ] || fail "a second install changed the tree: $(diff <(echo "$BEFORE") <(snapshot "$T"))"
rm -rf "$T"

# 18 — a host folder whose skills/ (or bin/) is itself a link into .agents/ is already shared:
#      nothing is replaced, nothing loops, the neighbours survive.
T=$(mktemp -d); mkdir -p "$T/.agents/skills" "$T/.agents/bin" "$T/.claude"
ln -s ../.agents/skills "$T/.claude/skills"; ln -s ../.agents/bin "$T/.claude/bin"
plant_decoys "$T"
"$INSTALL" --no-hooks "$T" >/dev/null 2>&1 || fail "whole-folder link layout failed"
[ -d "$T/.agents/skills/super-board" ] && [ ! -L "$T/.agents/skills/super-board" ] || fail "whole-folder link: skill turned into a self-link"
[ -f "$T/.claude/skills/super-board/SKILL.md" ] && [ -x "$T/.claude/bin/super-board-run.sh" ] || fail "whole-folder link: files missing"
decoys_intact "$T" || fail "whole-folder link: DECOYS DESTROYED"
rm -rf "$T"

# 19 — no symlinks (Windows without symlink rights): copy instead, so every path still resolves.
T=$(mktemp -d); FAKE=$(mktemp -d)
printf '#!/bin/sh\nexit 1\n' > "$FAKE/ln"; chmod +x "$FAKE/ln"
for run in 1 2; do
  OUT=$(PATH="$FAKE:$PATH" "$INSTALL" "$T" 2>&1) || fail "no-symlink install failed: $OUT"
  [ -f "$T/.claude/skills/super-board/SKILL.md" ] && [ -x "$T/.claude/bin/super-board-host.sh" ] \
    && [ -f "$T/.claude/hooks/guard-secrets.py" ] || fail "no-symlink install: .claude paths missing"
  cmp -s "$T/.claude/skills/super-board/SKILL.md" "$T/.agents/skills/super-board/SKILL.md" || fail "no-symlink: copy differs"
done
echo "$OUT" | grep -q "已複製" || fail "no-symlink install should say it copied, got: $OUT"
rm -rf "$T" "$FAKE"
