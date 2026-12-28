#!/usr/bin/env bash
# Symlink portable AI CLI configs and wire all CLIs to one shared global skills dir.
# Secrets, auth tokens, and local SQLite DBs stay untouched in $HOME.
#
# Usage:
#   ./ai-cli/link.sh [skills-dir]
#   AI_CLI_SKILLS_DIR=/path/to/skills ./ai-cli/link.sh
set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: $0 [skills-dir]"
  echo "Default skills-dir: \$AI_CLI_SKILLS_DIR or ~/Documents/University/agent-hub/.agents/skills"
  exit 0
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_HOME="${REAL_HOME:-$HOME}"
SKILLS_DIR="${1:-${AI_CLI_SKILLS_DIR:-$TARGET_HOME/Documents/University/agent-hub/.agents/skills}}"

link_file() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -f "$dst" && ! -L "$dst" ]] && ! cmp -s "$src" "$dst"; then
    cp -a "$dst" "${dst}.pre-dotfiles.bak"
    echo "[BACKUP] ${dst}.pre-dotfiles.bak"
  fi
  ln -sfn "$src" "$dst"
}

link_dir() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [[ -e "$dst" && ! -L "$dst" ]]; then
    echo "[WARN] Skipping $dst (real path exists; move/remove it first)" >&2
    return 0
  fi
  ln -sfn "$src" "$dst"
}

echo "Linking AI CLI configs into $TARGET_HOME..."

# Claude Code
link_file "$SCRIPT_DIR/claude/settings.json" "$TARGET_HOME/.claude/settings.json"

# Codex
link_file "$SCRIPT_DIR/codex/config.toml" "$TARGET_HOME/.codex/config.toml"

# Antigravity CLI (agy) / Gemini
link_file "$SCRIPT_DIR/gemini/antigravity-cli/settings.json" "$TARGET_HOME/.gemini/antigravity-cli/settings.json"
link_file "$SCRIPT_DIR/gemini/config/config.json"            "$TARGET_HOME/.gemini/config/config.json"
link_file "$SCRIPT_DIR/gemini/config/mcp_config.json"        "$TARGET_HOME/.gemini/config/mcp_config.json"
link_file "$SCRIPT_DIR/gemini/config/skills.json"            "$TARGET_HOME/.gemini/config/skills.json"

# Muse
link_file "$SCRIPT_DIR/muse/settings.json"        "$TARGET_HOME/.config/muse/settings.json"
link_file "$SCRIPT_DIR/muse/trust.json"           "$TARGET_HOME/.config/muse/trust.json"
link_file "$SCRIPT_DIR/muse/approval-policy.json" "$TARGET_HOME/.config/muse/approval-policy.json"

# OpenCode
link_file "$SCRIPT_DIR/opencode/opencode.json"            "$TARGET_HOME/.config/opencode/opencode.json"
link_file "$SCRIPT_DIR/opencode/opencode.jsonc"           "$TARGET_HOME/.config/opencode/opencode.jsonc"
link_file "$SCRIPT_DIR/opencode/package.json"             "$TARGET_HOME/.config/opencode/package.json"
link_file "$SCRIPT_DIR/opencode/plugin/llama-autostart.ts" "$TARGET_HOME/.config/opencode/plugin/llama-autostart.ts"

# Karigor
link_file "$SCRIPT_DIR/karigor/agent/config.yml" "$TARGET_HOME/.karigor/agent/config.yml"
for f in "$SCRIPT_DIR"/karigor/agent/commands/*.md; do
  [[ -e "$f" ]] || continue
  link_file "$f" "$TARGET_HOME/.karigor/agent/commands/$(basename "$f")"
done

# Global skills (one canonical directory wired to all AI CLIs)
if [[ -d "$SKILLS_DIR" ]]; then
  SKILLS_REAL="$(cd "$SKILLS_DIR" && pwd -P)"
  echo "Linking global skills -> $SKILLS_REAL"
  link_dir "$SKILLS_REAL" "$TARGET_HOME/.agents/skills"      # Codex, OpenCode, Karigor, Antigravity (~/.agents/skills)
  link_dir "$SKILLS_REAL" "$TARGET_HOME/.claude/skills"      # Claude Code, claude-local, OpenCode, Karigor
  link_dir "$SKILLS_REAL" "$TARGET_HOME/.config/muse/skills" # Muse

  # Secondary isolated Antigravity profile (agy2), if present
  AGY2_HOME="$TARGET_HOME/.local/share/agy2/home"
  if [[ -d "$AGY2_HOME" ]]; then
    link_dir "$SKILLS_REAL" "$AGY2_HOME/.agents/skills"
    if [[ -w "$AGY2_HOME/.gemini/config" ]] || [[ ! -e "$AGY2_HOME/.gemini/config" && -w "$AGY2_HOME" ]]; then
      link_file "$SCRIPT_DIR/gemini/config/skills.json" "$AGY2_HOME/.gemini/config/skills.json"
    else
      echo "[SKIP] $AGY2_HOME/.gemini/config/skills.json (read-only in this session; run from a normal shell if needed)"
    fi
  fi
else
  echo "[WARN] Skills directory not found: $SKILLS_DIR" >&2
  echo "       Clone agent_hub_rust or re-run: $0 /path/to/skills" >&2
fi

echo "Done."
