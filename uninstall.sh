#!/usr/bin/env bash
# uninstall.sh — hapus skill agent-loop dari harness yang dipilih.
#
#   bash uninstall.sh                 # semua harness yang terdeteksi
#   bash uninstall.sh --claude --dsh  # hanya harness yang disebut
#
# Yang dihapus HANYA: folder skill alp-* di tiap harness, command opencode
# alp-*.md, dan ~/.agent-loop/bin/. ~/.agent-loop/log/ tidak disentuh — di sana
# bisa ada job yang masih berjalan atau hasil gagal yang belum dicatat.
set -euo pipefail

SKILLS=(alp-plan alp-execute alp-review alp-job)
HARNESSES=(claude codex opencode dsh agy)
ALP_HOME="$HOME/.agent-loop"

harness_root() {
  case "$1" in
    claude)   printf '%s' "$HOME/.claude" ;;
    codex)    printf '%s' "${CODEX_HOME:-$HOME/.codex}" ;;
    opencode) printf '%s' "$HOME/.config/opencode" ;;
    dsh)      printf '%s' "${DSH_HOME:-$HOME/.dsh}" ;;
    agy)      printf '%s' "${AGY_CONFIG_DIR:-$HOME/.gemini/config}" ;;
  esac
}

selected=()
while [ $# -gt 0 ]; do
  case "$1" in
    --claude|--codex|--opencode|--dsh|--agy) selected+=("${1#--}"); shift ;;
    -h|--help) echo "Pemakaian: bash uninstall.sh [--claude] [--codex] [--opencode] [--dsh] [--agy]"; exit 0 ;;
    *) echo "✗ argumen tidak dikenal: $1" >&2; exit 64 ;;
  esac
done
if [ ${#selected[@]} -eq 0 ]; then
  for h in "${HARNESSES[@]}"; do
    if [ -d "$(harness_root "$h")" ]; then selected+=("$h"); fi
  done
fi

for h in "${selected[@]}"; do
  root="$(harness_root "$h")"
  [ -d "$root" ] || continue
  for skill in "${SKILLS[@]}"; do
    rm -rf "${root:?}/skills/$skill"
    if [ "$h" = "opencode" ]; then rm -f "$root/command/$skill.md"; fi
  done
  echo "✓ $h: skill alp-* dihapus"
done

# CLI dipakai bersama semua harness: hapus hanya bila tidak ada lagi harness
# yang masih memasang skill alp-*.
still_installed=()
for h in "${HARNESSES[@]}"; do
  root="$(harness_root "$h")"
  for skill in "${SKILLS[@]}"; do
    if [ -d "$root/skills/$skill" ]; then still_installed+=("$h"); break; fi
  done
done

if [ ${#still_installed[@]} -eq 0 ]; then
  rm -f "$ALP_HOME/bin/alp-job"
  rmdir "$ALP_HOME/bin" 2>/dev/null || true
  echo "✓ $ALP_HOME/bin dihapus ($ALP_HOME/log dibiarkan)"
else
  echo "✓ $ALP_HOME/bin dipertahankan — masih dipakai: ${still_installed[*]}"
fi
