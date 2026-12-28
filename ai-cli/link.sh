#!/usr/bin/env bash
# Wire the canonical agent skills into every AI CLI on this machine.
#
# Canonical source (single source of truth, in the agent_hub_rust repo):
#   ~/Documents/un/agent_hub_rust/.agents/skills   (54 skills, real files)
# Override with: link.sh [SKILLS_DIR]  or  SKILLS_DIR=/path link.sh
# Auto-detects the known clone locations (Mac + Arch layouts).
#
# Per CLI: ~/.agents/skills (whole-dir symlink when safe),
# ~/.claude/skills, ~/.codex/skills, ~/.config/opencode/skills,
# ~/.gemini/config/skills, ~/.karigor/agent/skills,
# ~/.local/share/muse/skills and ~/.config/muse/skills (legacy).
#
# Idempotent: re-running only (re)points symlinks. Real files/dirs that
# a CLI already owns (e.g. Codex .system/, Muse bundled/) are skipped,
# never overwritten. DRY_RUN=1 prints what would happen, changes nothing.
set -euo pipefail

SKILLS_DIR="${1:-${SKILLS_DIR:-}}"
if [ -z "$SKILLS_DIR" ]; then
  for cand in \
    "$HOME/Documents/un/agent_hub_rust/.agents/skills" \
    "$HOME/Documents/University/agent-hub/.agents/skills" \
    "$HOME/dotfiles/ai-cli/skills"; do
    if [ -d "$cand" ]; then
      SKILLS_DIR="$cand"
      break
    fi
  done
fi
if [ -z "$SKILLS_DIR" ] || [ ! -d "$SKILLS_DIR" ]; then
  echo "error: canonical skills dir not found; pass it as arg or SKILLS_DIR" >&2
  exit 1
fi

DRY_RUN="${DRY_RUN:-0}"
run() {
  if [ "$DRY_RUN" = "1" ]; then
    echo "would run: $*"
  else
    "$@"
  fi
}

link_into() {
  local target="$1" linked=0 skipped=0 d name dest
  run mkdir -p "$target"
  for d in "$SKILLS_DIR"/*/; do
    [ -f "$d/SKILL.md" ] || continue
    name="$(basename "$d")"
    dest="$target/$name"
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
      echo "skip (real dir/file exists): $dest"
      skipped=$((skipped + 1))
      continue
    fi
    run ln -sfn "${d%/}" "$dest"
    linked=$((linked + 1))
  done
  echo "$target: linked=$linked skipped=$skipped"
}

echo "canonical skills: $SKILLS_DIR"

# Shared agentskills.io dir: whole-dir symlink when it is absent or already
# a symlink; per-skill links when a real dir with local content exists.
AGENTS_DIR="$HOME/.agents/skills"
if [ -L "$AGENTS_DIR" ] || [ ! -e "$AGENTS_DIR" ]; then
  run mkdir -p "$(dirname "$AGENTS_DIR")"
  run ln -sfn "$SKILLS_DIR" "$AGENTS_DIR"
  echo "$AGENTS_DIR: whole-dir symlink -> $SKILLS_DIR"
else
  link_into "$AGENTS_DIR"
fi

link_into "$HOME/.claude/skills"
link_into "$HOME/.codex/skills"
link_into "$HOME/.config/opencode/skills"
link_into "$HOME/.gemini/config/skills"
link_into "$HOME/.karigor/agent/skills"
link_into "$HOME/.local/share/muse/skills"
link_into "$HOME/.config/muse/skills"

echo "done."
