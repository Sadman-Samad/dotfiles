# mac2017 branch

Setup for the 2017 Intel Mac (macOS 13 Ventura, i5-7267U).

Other branches (`main`, `arch`, `fedora`) hold Linux setups and are **not** affected by anything here.

## Layout

```
aerospace/aerospace.toml   # AeroSpace tiling WM config (per-display 1–10 workspaces, Ctrl+3 monitor toggle)
aerospace/ws.sh            # Monitor-aware workspace switch/move helper
ai-cli/                    # AI CLI configs, skills, commands, extensions (no secrets/DBs)
alacritty/                 # Alacritty config (Catppuccin Mocha, 0.85 opacity)
brew/Brewfile              # Minimal desktop-app bundle (aerospace, sketchybar, stats, ghostty, kitty, fonts)
chromium-brave/            # Lian browser: installer, policy, icon, 11 unpacked extensions (load-all launcher)
ghostty/config             # Ghostty terminal config (0.85 background opacity + blur)
git/gitconfig              # Git config
kitty/kitty.conf           # Kitty terminal config
nvim/                      # LazyVim config (TypeScript, Flutter, Prettier, auto-save + format)
p10k/p10k.zsh              # Powerlevel10k prompt
sketchybar/                # Custom Catppuccin Mocha top bar (AeroSpace, media, weather, stats, clock)
zsh/                       # zshrc, zshenv, zprofile
```

## Restore on a fresh macOS

```bash
# 1. Install Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# 2. Install desktop apps
brew bundle --file brew/Brewfile

# 3. Symlink configs into $HOME (GNU Stow style)
ln -sf "$PWD/aerospace/aerospace.toml" ~/.aerospace.toml
ln -sf "$PWD/git/gitconfig"            ~/.gitconfig
ln -sf "$PWD/zsh/zshrc"                ~/.zshrc
ln -sf "$PWD/zsh/zshenv"               ~/.zshenv
ln -sf "$PWD/zsh/zprofile"             ~/.zprofile
ln -sf "$PWD/p10k/p10k.zsh"            ~/.p10k.zsh
ln -sf "$PWD/ghostty/config"           "$HOME/Library/Application Support/com.mitchellh.ghostty/config"
ln -sf "$PWD/kitty/kitty.conf"         ~/.config/kitty/kitty.conf
ln -sfn "$PWD/alacritty/.config/alacritty" ~/.config/alacritty
ln -sfn "$PWD/chromium-brave" ~/.config/chromium-brave  # then run ~/.config/chromium-brave/install.sh
ln -sfn "$PWD/nvim/.config/nvim"       ~/.config/nvim
ln -sfn "$PWD/sketchybar"              ~/.config/sketchybar

# 4. Symlink AI CLI configs (secrets/auth tokens & chat DBs are intentionally excluded)
mkdir -p ~/.config/opencode ~/.codex ~/.config/muse/skills \
         ~/.local/share/muse/memory/projects/Users-sadmansamad-Documents-un-agent-hub-rust-a66b4751e22a3c01 \
         ~/.gemini/antigravity-cli ~/.gemini/config \
         ~/.karigor/agent/commands ~/.karigor/agent/extensions

# OpenCode
ln -sf "$PWD/ai-cli/opencode/opencode.jsonc" ~/.config/opencode/opencode.jsonc
ln -sf "$PWD/ai-cli/opencode/package.json"   ~/.config/opencode/package.json

# Codex
ln -sf "$PWD/ai-cli/codex/config.toml"       ~/.codex/config.toml

# Muse (settings, trust, custom skills, project memory)
ln -sf "$PWD/ai-cli/muse/settings.json"      ~/.config/muse/settings.json
ln -sf "$PWD/ai-cli/muse/trust.json"         ~/.config/muse/trust.json
for s in backend-laravel-php deploy-firebase-gcp mobile-flutter-expo; do
  mkdir -p ~/.config/muse/skills/"$s"
  ln -sf "$PWD/ai-cli/muse/skills/$s/SKILL.md" ~/.config/muse/skills/"$s"/SKILL.md
done
ln -sf "$PWD/ai-cli/muse/memory/Users-sadmansamad-Documents-un-agent-hub-rust-a66b4751e22a3c01/MEMORY.md" \
       ~/.local/share/muse/memory/projects/Users-sadmansamad-Documents-un-agent-hub-rust-a66b4751e22a3c01/MEMORY.md

# Antigravity CLI (agy) / Gemini
ln -sf "$PWD/ai-cli/gemini/antigravity-cli/settings.json" ~/.gemini/antigravity-cli/settings.json
ln -sf "$PWD/ai-cli/gemini/config/config.json"            ~/.gemini/config/config.json

# Karigor
ln -sf "$PWD/ai-cli/karigor/agent/config.yml" ~/.karigor/agent/config.yml
for f in "$PWD"/ai-cli/karigor/agent/commands/*.md; do
  ln -sf "$f" ~/.karigor/agent/commands/"$(basename "$f")"
done
ln -sf "$PWD/ai-cli/karigor/agent/extensions/notify-on-turn-end.ts" ~/.karigor/agent/extensions/notify-on-turn-end.ts

# Note: After restoring on a new PC, install the AI CLIs (codex & opencode via Brewfile/npm,
# plus agy, muse, karigor) and re-authenticate each CLI. If your username differs on the new PC,
# update the trusted project paths in codex/config.toml, muse/trust.json, and gemini/antigravity-cli/settings.json.

# 5. Enable in macOS
#    - AeroSpace: System Settings → General → Login Items → confirm "Allow in Background"
#      (start-at-login is already true in aerospace.toml)
#    - Stats: open app → Settings → General → Start at login
#    - SketchyBar:
#      brew trust --formula felixkratz/formulae/sketchybar
#      brew services start felixkratz/formulae/sketchybar
#    - Auto-hide native macOS menu bar:
#      osascript -e 'tell application "System Events" to set autohide menu bar of dock preferences to true'
```

## Workspace layout (AeroSpace)

| Workspace | App    |
|-----------|--------|
| 1         | Ghostty |
| 2         | Lian    |
| 3         | Kitty   |
| 4         | Google Chrome |
