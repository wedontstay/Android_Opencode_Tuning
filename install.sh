#!/usr/bin/env bash
# SHΞN™ · Android OpenCode Tuning — master installer
#
#   curl -fsSL https://raw.githubusercontent.com/wedontstay/Android_Opencode_Tuning/main/install.sh \
#     | bash -s -- <item-id> [options]
#
# Every item in this repo installs through this one script. The item id is the
# folder name under skills/ or setups/, so a newly added item works with no
# change to this file.
#
# Skill options (installed into the OpenCode / Claude Code skills directory):
#   --claude      install to ~/.claude/skills (read by BOTH Claude Code and OpenCode)
#   --project     install to ./.opencode/skills (current project only)
#   --skill-only  for an item that ships both a setup and a skill, install only the skill
#
# Setup options: anything else is passed to the item's own install.sh
#                (e.g. --yes, --no-cron).
#
# Catalog & docs: https://github.com/wedontstay/Android_Opencode_Tuning
set -eu

REPO="wedontstay/Android_Opencode_Tuning"
BRANCH="${SHEN_TUNING_BRANCH:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$BRANCH"
ARCHIVE="https://codeload.github.com/$REPO/tar.gz/refs/heads/$BRANCH"

say(){ printf '\033[36m[shen]\033[0m %s\n' "$*"; }
err(){ printf '\033[31m[shen]\033[0m %s\n' "$*" >&2; }

usage(){
  cat <<'EOF'
SHΞN™ Android OpenCode Tuning — installer

Usage:
  bash install.sh <item-id> [options]

Items (full catalog: https://github.com/wedontstay/Android_Opencode_Tuning):
  portable-android-build   skill: build signed Android APKs via GitHub Actions
  keybank                  setup + skill: rotating API key-bank for OpenCode
  rtl-chat                 setup: fix mixed Persian/English chat rendering (global AGENTS.md rule)

Skill options:
  --claude       install to ~/.claude/skills (Claude Code + OpenCode)
  --project      install to ./.opencode/skills (current project only)
  --skill-only   install only the skill of an item that also ships a setup

Setup options: anything else is passed to the item's install.sh (e.g. --yes, --no-cron).
EOF
}

ITEM=""
CLAUDE=0
PROJECT=0
SKILL_ONLY=0
PASS=()
for a in "$@"; do
  case "$a" in
    --claude)     CLAUDE=1 ;;
    --project)    PROJECT=1 ;;
    --skill-only) SKILL_ONLY=1 ;;
    -h|--help)    usage; exit 0 ;;
    -*)           PASS+=("$a") ;;
    *)            ITEM="$a" ;;
  esac
done

[ -n "$ITEM" ] || { usage; exit 1; }
case "$ITEM" in
  *[!a-z0-9-]*) err "invalid item id '$ITEM' (lowercase letters, digits, hyphens only)"; exit 2 ;;
esac

TMP="$(mktemp -d "${TMPDIR:-/tmp}/shen-tuning.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

url_exists(){ curl -fsSI "$1" >/dev/null 2>&1; }

fetch_repo(){
  [ -f "$TMP/.fetched" ] && return 0
  say "downloading repository snapshot…"
  curl -fsSL "$ARCHIVE" | tar -xz --strip-components=1 -C "$TMP"
  : > "$TMP/.fetched"
}

install_skill(){
  local id="$1" root dir
  if [ "$PROJECT" = 1 ]; then
    root="$PWD/.opencode/skills"
  elif [ "$CLAUDE" = 1 ]; then
    root="$HOME/.claude/skills"
  else
    root="${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills"
  fi
  dir="$root/$id"
  mkdir -p "$dir"
  # Full folder (SKILL.md + any supporting files) when possible, single file as a fallback.
  if fetch_repo && [ -f "$TMP/skills/$id/SKILL.md" ]; then
    cp -a "$TMP/skills/$id/." "$dir/"
    rm -f "$dir/README.md"   # repo landing page, not part of the skill payload
  else
    curl -fsSL "$RAW/skills/$id/SKILL.md" -o "$dir/SKILL.md"
  fi
  say "skill '$id' installed → $dir/SKILL.md"
  if [ "$CLAUDE" = 1 ]; then
    say "note: ~/.claude/skills is read by both Claude Code and OpenCode."
  fi
  say "restart OpenCode / start a new session so the skill becomes available."
}

if [ "$SKILL_ONLY" != 1 ] && url_exists "$RAW/setups/$ITEM/install.sh"; then
  say "item '$ITEM' is a setup — running its installer…"
  fetch_repo
  cd "$TMP/setups/$ITEM"
  exec bash ./install.sh ${PASS[@]+"${PASS[@]}"}
elif url_exists "$RAW/skills/$ITEM/SKILL.md"; then
  install_skill "$ITEM"
else
  err "unknown item '$ITEM'."
  err "browse the catalog: https://github.com/$REPO"
  exit 1
fi