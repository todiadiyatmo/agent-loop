#!/usr/bin/env bash
# install.sh — pasang skill agent-loop (alp-plan, alp-prepare, alp-execute,
# alp-review, alp-job) ke harness yang dipilih, plus CLI alp-job ke ~/.agent-loop/bin/.
#
#   bash install.sh                 # semua harness yang terdeteksi
#   bash install.sh --claude --dsh  # hanya harness yang disebut
#
# Installer ini HANYA menyalin file. Ia tidak menulis blok ke AGENTS.md atau
# CLAUDE.md global, tidak menyentuh ~/.bashrc / ~/.zshrc, tidak memasang agent,
# plugin, atau registrasi opencode.json.
#
# Overlay: setiap skills/{skill}/SKILL.md memuat dua baris marker
# `<!-- alp:harness-header -->` dan `<!-- alp:harness-footer -->`. Isinya diambil
# dari blok bernama sama di skills-overlay/{harness}/{skill}/SKILL.md. Slot tanpa
# blok → baris marker dihapus. File terpasang tidak pernah memuat `alp:harness-`.
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS=(alp-plan alp-prepare alp-execute alp-review alp-job)
HARNESSES=(claude codex opencode dsh agy)
MARKER_PREFIX="alp:harness-"
ALP_HOME="$HOME/.agent-loop"
# Catatan instalasi: satu baris `harness<TAB>folder skill` per lokasi yang
# pernah dipasang. uninstall.sh membacanya, jadi root khusus (CODEX_HOME, dst.)
# tetap dikenali walau variabelnya tidak diekspor saat uninstall.
INSTALLS="$ALP_HOME/installs"

usage() {
  cat <<'EOF'
Pemakaian: bash install.sh [--claude] [--codex] [--opencode] [--dsh] [--agy]

Tanpa flag: pasang ke semua harness yang folder konfigurasinya sudah ada.
EOF
}

# Root konfigurasi tiap harness — dipakai untuk deteksi.
harness_root() {
  case "$1" in
    claude)   printf '%s' "$HOME/.claude" ;;
    codex)    printf '%s' "${CODEX_HOME:-$HOME/.codex}" ;;
    opencode) printf '%s' "$HOME/.config/opencode" ;;
    dsh)      printf '%s' "${DSH_HOME:-$HOME/.dsh}" ;;
    agy)      printf '%s' "${AGY_CONFIG_DIR:-$HOME/.gemini/config}" ;;
  esac
}

harness_skills_dir() { printf '%s/skills' "$(harness_root "$1")"; }

# Isi satu slot dari file overlay; kosong bila tidak ada.
overlay_block() {
  awk -v open_tag="<!-- $MARKER_PREFIX$2 -->" -v close_tag="<!-- /$MARKER_PREFIX$2 -->" '
    $0 == open_tag  { inblock = 1; next }
    $0 == close_tag { inblock = 0; next }
    inblock { print }
  ' "$1"
}

# File overlay hanya boleh berisi blok header/footer dan baris kosong. Teks di
# luar blok adalah error, bukan sesuatu yang dibuang diam-diam.
validate_overlay() {
  awk -v prefix="$MARKER_PREFIX" '
    BEGIN { inblock = 0; ok = 1
            open_re  = "^<!-- " prefix "(header|footer) -->$"
            close_re = "^<!-- /" prefix "(header|footer) -->$" }
    $0 ~ open_re  { if (inblock) { print "  blok bersarang: " $0 > "/dev/stderr"; ok = 0 } inblock = 1; next }
    $0 ~ close_re { if (!inblock) { print "  penutup tanpa pembuka: " $0 > "/dev/stderr"; ok = 0 } inblock = 0; next }
    inblock { next }
    /^[[:space:]]*$/ { next }
    { print "  teks di luar blok overlay: " $0 > "/dev/stderr"; ok = 0 }
    END { if (inblock) { print "  blok tidak ditutup" > "/dev/stderr"; ok = 0 }; exit ok ? 0 : 1 }
  ' "$1"
}

# Rakit satu SKILL.md: kanonik + blok overlay di posisi marker.
assemble_skill() {
  local canonical="$1" overlay="$2" out="$3" header="" footer=""
  if [ -f "$overlay" ]; then
    header="$(overlay_block "$overlay" header)"
    footer="$(overlay_block "$overlay" footer)"
  fi
  # Slot kosong: baris marker dihapus, begitu pula satu baris kosong sesudahnya,
  # supaya file terpasang tidak menyisakan celah ganda.
  HEADER="$header" FOOTER="$footer" awk -v prefix="$MARKER_PREFIX" '
    function put(s) { buf[++n] = s }
    $0 == "<!-- " prefix "header -->" {
      if (ENVIRON["HEADER"] != "") put(ENVIRON["HEADER"]); else skip_blank = 1
      next
    }
    $0 == "<!-- " prefix "footer -->" {
      if (ENVIRON["FOOTER"] != "") put(ENVIRON["FOOTER"])
      next
    }
    skip_blank && /^[[:space:]]*$/ { skip_blank = 0; next }
    { skip_blank = 0; put($0) }
    END {
      while (n > 0 && buf[n] ~ /^[[:space:]]*$/) n--
      for (i = 1; i <= n; i++) print buf[i]
    }
  ' "$canonical" > "$out"
  if grep -q "$MARKER_PREFIX" "$out"; then
    echo "✗ marker tersisa di $out" >&2
    return 1
  fi
}

install_harness() {
  local harness="$1" root dest skill canonical overlay
  root="$(harness_root "$harness")"
  if [ "$harness" = "agy" ] && [ ! -d "$root" ]; then
    echo "⚠ agy: $root tidak ada — dilewati, folder tidak dibuat"
    return 0
  fi
  dest="$(harness_skills_dir "$harness")"
  mkdir -p "$dest"
  for skill in "${SKILLS[@]}"; do
    canonical="$SRC_DIR/skills/$skill/SKILL.md"
    overlay="$SRC_DIR/skills-overlay/$harness/$skill/SKILL.md"
    if [ -f "$overlay" ] && ! validate_overlay "$overlay"; then
      echo "✗ overlay tidak valid: $overlay" >&2
      exit 1
    fi
    rm -rf "${dest:?}/$skill"
    cp -R "$SRC_DIR/skills/$skill" "$dest/$skill"
    assemble_skill "$canonical" "$overlay" "$dest/$skill/SKILL.md"
  done
  if [ "$harness" = "opencode" ]; then
    mkdir -p "$root/command"
    for skill in "${SKILLS[@]}"; do
      cp "$SRC_DIR/skills-overlay/opencode/command/$skill.md" "$root/command/$skill.md"
    done
  fi
  mkdir -p "$ALP_HOME"
  touch "$INSTALLS"
  if ! grep -qxF "$harness	$dest" "$INSTALLS"; then
    printf '%s\t%s\n' "$harness" "$dest" >> "$INSTALLS"
  fi
  echo "✓ $harness: ${#SKILLS[@]} skill → $dest"
}

# ---- argumen ---------------------------------------------------------------

selected=()
while [ $# -gt 0 ]; do
  case "$1" in
    --claude|--codex|--opencode|--dsh|--agy) selected+=("${1#--}"); shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "✗ argumen tidak dikenal: $1" >&2; usage >&2; exit 64 ;;
  esac
done

if [ ${#selected[@]} -eq 0 ]; then
  for h in "${HARNESSES[@]}"; do
    if [ -d "$(harness_root "$h")" ]; then selected+=("$h"); fi
  done
  if [ ${#selected[@]} -eq 0 ]; then
    echo "✗ tidak ada harness terdeteksi — sebutkan dengan flag, mis. --claude" >&2
    exit 1
  fi
fi

for h in "${selected[@]}"; do install_harness "$h"; done

mkdir -p "$ALP_HOME/bin" "$ALP_HOME/log"
chmod 700 "$ALP_HOME/log"
cp "$SRC_DIR/skills/alp-job/scripts/alp-job" "$ALP_HOME/bin/alp-job"
chmod 755 "$ALP_HOME/bin/alp-job"
echo "✓ CLI → $ALP_HOME/bin/alp-job"
