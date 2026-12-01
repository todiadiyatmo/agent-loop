#!/usr/bin/env bash
# tests/smoke.sh — pasang agent-loop ke HOME sandbox di dalam folder repo ini,
# lalu periksa hasilnya. Tidak pernah menyentuh HOME asli.
#
#   bash tests/smoke.sh
#   SMOKE_HOME=tmp/smoke-lain bash tests/smoke.sh
#
# Setiap run membuat sandbox BARU miliknya sendiri, `run.XXXXXX`, di dalam
# folder induk ./tmp/smoke-home (tmp/ di-gitignore). SMOKE_HOME hanya mengganti
# folder induk itu, dan hanya boleh menunjuk — secara fisik, setelah symlink
# diurai — ke dalam ./tmp/ repo ini. Isi folder induk tidak pernah dihapus;
# cleanup hanya menghapus sandbox run ini (saat lulus), dan menyisakannya saat
# gagal supaya bisa diperiksa. Dua run bersamaan tidak saling menyentuh.
set -uo pipefail

ROOT="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REAL_HOME="$HOME"
PARENT="${SMOKE_HOME:-$ROOT/tmp/smoke-home}"
case "$PARENT" in /*) ;; *) PARENT="$ROOT/$PARENT" ;; esac

mkdir -p "$ROOT/tmp"
# Urai path fisik folder induk tanpa membuatnya dulu: naik sampai menemukan
# leluhur yang ada, urai leluhur itu dengan `cd -P`, lalu sambungkan sisanya.
physical() {
  local p="$1" rest=""
  while [ ! -d "$p" ]; do
    case "$(basename "$p")" in ..|.) echo ""; return ;; esac
    rest="/$(basename "$p")$rest"; p="$(dirname "$p")"
  done
  printf '%s%s' "$(cd -P "$p" && pwd)" "$rest"
}
PARENT_PHYS="$(physical "$PARENT")"
case "$PARENT_PHYS" in
  "$ROOT/tmp/"?*) ;;
  *) echo "✗ SMOKE_HOME harus berada di dalam $ROOT/tmp/ (dapat: '$PARENT')" >&2; exit 64 ;;
esac
mkdir -p "$PARENT_PHYS"
SB="$(mktemp -d "$PARENT_PHYS/run.XXXXXX")" || { echo "✗ gagal membuat sandbox" >&2; exit 1; }

export HOME="$SB"
unset CODEX_HOME DSH_HOME AGY_CONFIG_DIR
SKILLS=(alp-plan alp-prepare alp-execute alp-review alp-job)

pass=0; fail=0
ok()  { pass=$((pass + 1)); printf '  ok    %s\n' "$1"; }
bad() { fail=$((fail + 1)); printf '  GAGAL %s\n' "$1"; }
check() { local msg="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$msg"; else bad "$msg"; fi; }
section() { printf '\n== %s\n' "$1"; }

# Assertion yang butuh lebih dari satu perintah ditulis sebagai fungsi: path
# masuk sebagai argumen ("$1"), tidak pernah disisipkan ke teks `bash -c`,
# jadi spasi, apostrof, atau karakter shell lain di nama folder tetap data.
no_marker()      { ! grep -rq 'alp:harness-' "$1"; }
frontmatter_ok() { [ "$(head -n 1 "$1")" = "---" ]; }
count_files()    { local n=0 p; for p in "$1"/$2; do [ -e "$p" ] && n=$((n + 1)); done; [ "$n" -eq "$3" ]; }
none_match()     { count_files "$1" "$2" 0; }
dsh_order_ok() {
  local h t
  h="$(grep -n 'Harness: DeepSeek Harness (DSH)' "$1" | head -n 1 | cut -d: -f1)"
  t="$(grep -n '^# ' "$1" | head -n 1 | cut -d: -f1)"
  [ -n "$h" ] && [ -n "$t" ] && [ "$h" -lt "$t" ] && tail -n 3 "$1" | grep -q 'ya/tidak\|polos'
}
same_as_canonical() {
  diff <(grep -v 'alp:harness-' "$1" | cat -s | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}') \
       <(cat -s "$2") >/dev/null
}
skills_max_lines() { local f; for f in "$1"/skills/*/SKILL.md; do [ "$(wc -l < "$f")" -le "$2" ] || return 1; done; }

cleanup() {
  if [ "$fail" -eq 0 ]; then rm -rf "$SB"; else echo "sandbox disisakan: $SB"; fi
}
trap cleanup EXIT

mkdir -p "$SB/.claude" "$SB/.codex" "$SB/.config/opencode" "$SB/.dsh"
mkdir -p "$SB/.claude/skills/skill-lain" && echo "jangan dihapus" > "$SB/.claude/skills/skill-lain/SKILL.md"

skills_dir() {
  case "$1" in
    claude) echo "$SB/.claude/skills" ;; codex) echo "$SB/.codex/skills" ;;
    opencode) echo "$SB/.config/opencode/skills" ;; dsh) echo "$SB/.dsh/skills" ;;
    agy) echo "$SB/.gemini/config/skills" ;;
  esac
}

# ---------------------------------------------------------------------------
section "install tanpa flag (agy tidak terdeteksi)"
out="$(bash "$ROOT/install.sh" 2>&1)"; rc=$?
check "install.sh exit 0" test "$rc" -eq 0
check "agy tidak dibuat" test ! -e "$SB/.gemini"

section "install --agy tanpa root config"
out="$(bash "$ROOT/install.sh" --agy 2>&1)"; rc=$?
check "exit 0" test "$rc" -eq 0
check "mencetak peringatan" grep -q "dilewati" <<<"$out"
check "folder agy tetap tidak dibuat" test ! -e "$SB/.gemini"

section "install --agy dengan root config"
mkdir -p "$SB/.gemini/config"
check "install.sh --agy exit 0" bash "$ROOT/install.sh" --agy
check "install ulang (idempoten) exit 0" bash "$ROOT/install.sh"

# ---------------------------------------------------------------------------
section "lima skill per harness, tanpa marker tersisa"
for h in claude codex opencode dsh agy; do
  d="$(skills_dir "$h")"
  for s in "${SKILLS[@]}"; do
    check "$h/$s/SKILL.md ada" test -s "$d/$s/SKILL.md"
  done
  check "$h: tidak ada 'alp:harness-'" no_marker "$d"
  check "$h: frontmatter utuh" frontmatter_ok "$d/alp-plan/SKILL.md"
done
check "opencode: 5 command alp-*.md" count_files "$SB/.config/opencode/command" 'alp-*.md' 5
check "skill lain tidak tersentuh" grep -q "jangan dihapus" "$SB/.claude/skills/skill-lain/SKILL.md"

section "isi overlay tersisip"
check "claude alp-job: timeout: 600000"    grep -q "timeout: 600000"    "$(skills_dir claude)/alp-job/SKILL.md"
check "codex alp-job: timeout_ms: 320000"  grep -q "timeout_ms: 320000" "$(skills_dir codex)/alp-job/SKILL.md"
check "opencode alp-job: timeout: 320000"  grep -q "timeout: 320000"    "$(skills_dir opencode)/alp-job/SKILL.md"
check "dsh alp-job: timeoutMs: 320000"     grep -q "timeoutMs: 320000"  "$(skills_dir dsh)/alp-job/SKILL.md"
check "agy alp-job: run_command"           grep -q "run_command"        "$(skills_dir agy)/alp-job/SKILL.md"
for s in "${SKILLS[@]}"; do
  f="$(skills_dir dsh)/$s/SKILL.md"
  check "dsh $s: header DSH" grep -q "Harness: DeepSeek Harness (DSH)" "$f"
  check "dsh $s: footer DSH" grep -q "Harness: DSH — aturan yang menang" "$f"
  check "dsh $s: header sebelum H1, footer di akhir" dsh_order_ok "$f"
done
check "claude alp-plan tanpa overlay = kanonik tanpa marker" \
  same_as_canonical "$ROOT/skills/alp-plan/SKILL.md" "$(skills_dir claude)/alp-plan/SKILL.md"

# ---------------------------------------------------------------------------
section "CLI alp-job terpasang — kontrak exit code"
J="$SB/.agent-loop/bin/alp-job"
check "CLI executable" test -x "$J"
exp() { local want="$1"; shift; "$@" >/dev/null 2>&1; local got=$?
        if [ "$got" -eq "$want" ]; then ok "exit $want: ${*:2}"; else bad "exit $want (dapat $got): ${*:2}"; fi; }
exp 0  "$J" run --session smoke --task ok -- true
exp 0  "$J" wait smoke-ok-true --every 1
exp 0  "$J" run --session smoke --task bad -- false
exp 1  "$J" wait smoke-bad-false --every 1
exp 0  "$J" clean smoke-bad-false
exp 2  "$J" wait id-tidak-ada
exp 64 "$J" run --task tanpa-session -- true
exp 0  "$J" run --session smoke --task slow -- sleep 3
exp 3  "$J" run --session smoke --task slow -- sleep 3
exp 75 "$J" wait smoke-slow-sleep-3 --timeout 1 --every 1
exp 0  "$J" wait smoke-slow-sleep-3 --every 1
exp 0  "$J" run --session smoke --task kil -- sleep 30
exp 0  "$J" kill smoke-kil-sleep-30
exp 4  "$J" wait smoke-kil-sleep-30
check "log di \$HOME/.agent-loop/log" test -f "$SB/.agent-loop/log/smoke-kil-sleep-30.meta"
echo korban > "$SB/.agent-loop/korban.log"
exp 64 "$J" clean ../korban
exp 64 "$J" status sub/korban
check "id berkomponen path tidak menyentuh berkas di luar log" test -f "$SB/.agent-loop/korban.log"
# PID yang dipakai ulang proses lain: catatan job menunjuk ke proses uji milik
# test ini, dengan identitas yang tidak cocok. kill tidak boleh menyinyalnya.
sleep 300 & ASING=$!
printf '{"id":"smoke-asing","session":"smoke","task":"t","command":"x","cwd":"/","harness":"x","started":1}\n' \
  > "$SB/.agent-loop/log/smoke-asing.meta"
echo "$ASING" > "$SB/.agent-loop/log/smoke-asing.pid"
echo "bukan-identitas-ini" > "$SB/.agent-loop/log/smoke-asing.start"
exp 0 "$J" kill smoke-asing
check "PID milik proses lain tidak disinyal" kill -0 "$ASING"
exp 4 "$J" status smoke-asing
exp 0 "$J" clean smoke-asing
kill "$ASING" 2>/dev/null; wait "$ASING" 2>/dev/null

# ---------------------------------------------------------------------------
section "uninstall"
check "uninstall --claude saja exit 0" bash "$ROOT/uninstall.sh" --claude
check "uninstall parsial: CLI bersama dipertahankan" test -x "$SB/.agent-loop/bin/alp-job"
check "uninstall parsial: skill codex tetap" test -f "$SB/.codex/skills/alp-plan/SKILL.md"
check "uninstall.sh exit 0" bash "$ROOT/uninstall.sh"
for h in claude codex opencode dsh agy; do
  check "$h: alp-* hilang" none_match "$(skills_dir "$h")" 'alp-*' 
done
check "opencode: command alp-* hilang" none_match "$SB/.config/opencode/command" 'alp-*.md' 
check "skill lain masih ada" test -f "$SB/.claude/skills/skill-lain/SKILL.md"
check "~/.agent-loop/bin hilang" test ! -e "$SB/.agent-loop/bin"
check "~/.agent-loop/log tetap (berisi job)" test -f "$SB/.agent-loop/log/smoke-kil-sleep-30.meta"

# ---------------------------------------------------------------------------
section "repo"
check "docs/tutorial.md ada" test -s "$ROOT/docs/tutorial.md"
check "docs/prd/prd-01-sistem-gudang.md ada" test -s "$ROOT/docs/prd/prd-01-sistem-gudang.md"
check "SKILL.md kanonik <= 400 baris" skills_max_lines "$ROOT" 400
check "HOME asli tidak tersentuh" test ! -e "$REAL_HOME/.agent-loop/log/smoke-ok-true.meta"

printf '\n%d ok, %d gagal\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
