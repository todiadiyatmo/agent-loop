#!/usr/bin/env bash
# uninstall.sh — hapus skill agent-loop dari harness yang dipilih.
#
#   bash uninstall.sh                 # semua harness yang terdeteksi
#   bash uninstall.sh --claude --dsh  # hanya harness yang disebut
#
# Yang dihapus HANYA: folder skill alp-* di tiap harness (root dari env saat ini
# dan root yang tercatat di ~/.agent-loop/installs saat install), command
# opencode alp-*.md, catatan installs untuk lokasi yang sudah kosong, dan
# ~/.agent-loop/bin/ bila tidak ada harness lain yang masih memakainya.
# ~/.agent-loop/log/ tidak disentuh — di sana bisa ada job yang masih berjalan
# atau hasil gagal yang belum dicatat.
set -euo pipefail

SKILLS=(alp-plan alp-prepare alp-execute alp-review alp-job)
HARNESSES=(claude codex opencode dsh agy)
ALP_HOME="$HOME/.agent-loop"
INSTALLS="$ALP_HOME/installs"   # ditulis install.sh: harness<TAB>folder skill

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
# Semua folder skill sebuah harness: root dari env saat ini, ditambah setiap
# folder yang tercatat di $INSTALLS untuk harness itu.
skill_dirs() {
  printf '%s/skills\n' "$(harness_root "$1")"
  if [ -f "$INSTALLS" ]; then
    awk -F'\t' -v h="$1" '$1 == h { print $2 }' "$INSTALLS"
  fi
}

has_alp() {
  local skill
  for skill in "${SKILLS[@]}"; do [ -d "$1/$skill" ] && return 0; done
  return 1
}

if [ ${#selected[@]} -eq 0 ]; then
  for h in "${HARNESSES[@]}"; do
    if [ -d "$(harness_root "$h")" ] || { [ -f "$INSTALLS" ] && awk -F'\t' -v h="$h" '$1 == h { f = 1 } END { exit !f }' "$INSTALLS"; }; then
      selected+=("$h")
    fi
  done
fi

for h in "${selected[@]}"; do
  removed=0
  while IFS= read -r dir; do
    [ -n "$dir" ] && [ -d "$dir" ] || continue
    for skill in "${SKILLS[@]}"; do
      if [ -d "$dir/$skill" ]; then rm -rf "${dir:?}/$skill"; removed=1; fi
      if [ "$h" = "opencode" ]; then rm -f "$(dirname "$dir")/command/$skill.md"; fi
    done
  done < <(skill_dirs "$h" | sort -u)
  echo "✓ $h: skill alp-* dihapus$([ "$removed" -eq 1 ] || echo " (tidak ada yang terpasang)")"
done

# CLI dipakai bersama semua harness: hapus hanya bila tidak ada lagi folder —
# dari env saat ini maupun yang tercatat — yang masih memuat skill alp-*.
still_installed=()
for h in "${HARNESSES[@]}"; do
  while IFS= read -r dir; do
    if [ -n "$dir" ] && has_alp "$dir"; then still_installed+=("$h"); break; fi
  done < <(skill_dirs "$h" | sort -u)
done

# Pangkas catatan: simpan hanya lokasi yang masih memuat skill alp-*.
if [ -f "$INSTALLS" ]; then
  kept=""
  while IFS=$'\t' read -r h dir; do
    if [ -n "$dir" ] && has_alp "$dir"; then kept="$kept$h"$'\t'"$dir"$'\n'; fi
  done < "$INSTALLS"
  if [ -n "$kept" ]; then printf '%s' "$kept" > "$INSTALLS"; else rm -f "$INSTALLS"; fi
fi

if [ ${#still_installed[@]} -eq 0 ]; then
  rm -f "$ALP_HOME/bin/alp-job"
  rmdir "$ALP_HOME/bin" 2>/dev/null || true
  echo "✓ $ALP_HOME/bin dihapus ($ALP_HOME/log dibiarkan)"
else
  echo "✓ $ALP_HOME/bin dipertahankan — masih dipakai: ${still_installed[*]}"
fi
