#!/usr/bin/env bash
# SHΞN™ · rtl-chat — installs the Persian/English chat-writing rule (AGENTS.md)
# Safe to re-run.  Usage:  bash install.sh [--uninstall]
set -eu

UNINSTALL=0
for a in "$@"; do
  case "$a" in
    --uninstall) UNINSTALL=1 ;;
    -h|--help)
      cat <<'EOF'
Usage: bash install.sh [--uninstall]

Installs the global AGENTS.md writing rule from RTL-CHAT-PACK.md into:
  ${XDG_CONFIG_HOME:-$HOME/.config}/opencode/AGENTS.md

Options:
  --uninstall   remove the installed rule block (keeps other content)
EOF
      exit 0 ;;
    *) ;;
  esac
done

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACK="$SRC/RTL-CHAT-PACK.md"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
TARGET="$CFG/AGENTS.md"
BEGIN='<!-- BEGIN-AGENTS-MD -->'
END='<!-- END-AGENTS-MD -->'

say(){ printf '\033[36m[rtl-chat]\033[0m %s\n' "$*"; }
err(){ printf '\033[31m[rtl-chat]\033[0m %s\n' "$*" >&2; }

if [ "$UNINSTALL" = 1 ]; then
  if [ ! -f "$TARGET" ]; then
    say "nothing to remove: $TARGET does not exist"
    exit 0
  fi
  if ! grep -Fqx "$BEGIN" "$TARGET" || ! grep -Fqx "$END" "$TARGET"; then
    err "no marked rule block found in $TARGET"
    err "remove it manually (see section 6 of RTL-CHAT-PACK.md)."
    exit 1
  fi
  TMP="$(mktemp)"
  awk -v s="$BEGIN" -v e="$END" '
    $0==s {skip=1; next}
    $0==e {skip=0; next}
    !skip {print}
  ' "$TARGET" > "$TMP"
  # Drop trailing blank lines, then write back or delete an empty file.
  awk 'NF{last=NR} {lines[NR]=$0} END{for(i=1;i<=last;i++) print lines[i]}' "$TMP" > "$TMP.clean"
  if [ -s "$TMP.clean" ]; then
    mv "$TMP.clean" "$TARGET"
    say "rule block removed from $TARGET (other content kept)"
  else
    rm -f "$TARGET" "$TMP.clean"
    say "rule block removed and empty $TARGET deleted"
  fi
  rm -f "$TMP"
  exit 0
fi

[ -f "$PACK" ] || { err "missing $PACK"; exit 1; }

TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
PAYLOAD="$TMPD/payload.md"
BLOCK="$TMPD/block.md"

# The fenced block between the markers is the actual AGENTS.md payload.
awk -v s="$BEGIN" -v e="$END" '$0==s{f=1;next} $0==e{f=0} f' "$PACK" | sed '1d;$d' > "$PAYLOAD"
[ -s "$PAYLOAD" ] || { err "could not extract rule block from $PACK"; exit 1; }

{
  printf '%s\n' "$BEGIN"
  cat "$PAYLOAD"
  printf '%s\n' "$END"
} > "$BLOCK"

mkdir -p "$CFG"
if [ -f "$TARGET" ]; then
  if grep -Fqx "$BEGIN" "$TARGET" && grep -Fqx "$END" "$TARGET"; then
    [ -f "$TARGET.bak" ] || cp "$TARGET" "$TARGET.bak"
    NEW="$TMPD/new.md"
    awk -v s="$BEGIN" -v e="$END" -v bf="$BLOCK" '
      BEGIN { while ((getline line < bf) > 0) block[++n]=line }
      $0==s { for (i=1;i<=n;i++) print block[i]; skip=1; next }
      $0==e { skip=0; next }
      !skip { print }
    ' "$TARGET" > "$NEW"
    mv "$NEW" "$TARGET"
    say "updated rule block in $TARGET (backup: $TARGET.bak)"
  elif grep -Fq '# قاعده‌ی نوشتار فارسی و انگلیسی' "$TARGET"; then
    say "rule already present in $TARGET (manual install) — leaving it untouched"
  else
    [ -f "$TARGET.bak" ] || cp "$TARGET" "$TARGET.bak"
    { printf '\n'; cat "$BLOCK"; } >> "$TARGET"
    say "appended rule block to existing $TARGET (backup: $TARGET.bak)"
  fi
else
  cat "$BLOCK" > "$TARGET"
  say "installed rule → $TARGET"
fi

if command -v python3 >/dev/null 2>&1; then
  python3 - "$TARGET" <<'PY'
import sys
s = open(sys.argv[1], encoding='utf-8').read()
print(f"[rtl-chat] check: RLE={s.count(chr(0x202b))} PDF={s.count(chr(0x202c))}")
PY
fi

say "done. Open a new chat / restart OpenCode so the rule is loaded."
