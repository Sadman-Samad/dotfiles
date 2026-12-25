# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

if [[ -f "/opt/homebrew/bin/brew" ]];then
  # If you're using macOS, you'll want this enabled
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
source "${ZINIT_HOME}/zinit.zsh"

# Add in Powerlevel10k
zinit ice depth=1; zinit light romkatv/powerlevel10k

# Add in zsh plugins
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

# Essential additions
zinit light hlissner/zsh-autopair
zinit light zdharma-continuum/history-search-multi-word
zinit light MichaelAquilina/zsh-you-should-use

# Add in snippets
# Basic
zinit snippet OMZP::git
zinit snippet OMZP::sudo
zinit snippet OMZP::archlinux
zinit snippet OMZP::fzf
zinit snippet OMZP::command-not-found

# TOOLS

zinit snippet OMZP::tmux
zinit snippet OMZP::ssh
zinit snippet OMZP::rsync
zinit snippet OMZP::ansible
# zinit snippet https://github.com/ohmyzsh/ohmyzsh/blob/master/plugins/pass/_pass

# Programming 
zinit snippet OMZP::python
zinit snippet OMZP::pip
zinit snippet OMZP::postgres
zinit snippet OMZP::node
zinit snippet OMZP::npm
zinit snippet OMZP::yarn

# Development tools
zinit snippet OMZP::extract
zinit snippet OMZP::docker
zinit snippet OMZP::docker-compose
# Load completions
autoload -Uz compinit && compinit

zinit cdreplay -q

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Keybindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# Completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# Aliases

alias ls='eza --color=always --long --git --icons=always'
alias v='nvim .'
alias vi='nvim'
alias t='tmux-se'
alias c='clear'
alias fv='nvim $(fd . -H ~ | fzf --algo=v1 -m --preview="bat --color=always {}")'
alias fp='tmux-se'

# Claude Code aliases
alias cc='claude'
alias ccy='claude --resume --dangerously-skip-permissions'  # Yellow mode - skip permissions
alias ccc='claude --continue'  # Continue most recent conversation
alias ccr='claude --resume'    # Resume session interactively
alias ccp='claude -p'          # Print mode - query and exit
alias ccv='claude --verbose'   # Verbose logging
alias ccu='claude update'      # Update Claude Code
alias ccm='claude mcp'         # MCP server configuration

# Muse Code wrapper & aliases (keep approval prompts on + allow SSH git push in interactive/resume runs)
muse() {
  case "${1:-}" in
    exec|config|export|trace|model-profile|skills|voice|plugins|sandbox|schema|serve|attach|acp|session-message|sessions|mcp|auth|login|logout|usage|init|-h|--help|-V|--version)
      command muse "$@"
      return
      ;;
  esac
  local -a extra=()
  local has_approval=0 has_net=0 arg
  for arg in "$@"; do
    case "$arg" in
      --yolo|--permission-profile|--permission-profile=*) has_approval=1; has_net=1 ;;
      --approval-mode|--approval-mode=*|--disable-approval) has_approval=1 ;;
      --sandbox-network|--sandbox-network=*|--disable-sandbox) has_net=1 ;;
    esac
  done
  (( has_approval )) || extra+=(--approval-mode on-request)
  (( has_net )) || extra+=(--sandbox-network enabled)
  if [[ "${1:-}" == "resume" ]]; then
    shift
    command muse resume "${extra[@]}" "$@"
  else
    command muse "${extra[@]}" "$@"
  fi
}
alias ms='muse'
alias msr='muse resume'
alias msy='muse --disable-sandbox'
alias msry='muse resume --disable-sandbox'

# ADD Env

export PATH="$HOME/dotfiles:$PATH"
export PATH="$HOME/.local/script:$PATH"
[[ -d "/opt/flutter/bin" ]] && export PATH="/opt/flutter/bin:$PATH"
[[ -d "$HOME/.config/composer/vendor/bin" ]] && export PATH="$PATH:$HOME/.config/composer/vendor/bin"
# bun
export BUN_INSTALL="$HOME/.bun"
[[ -d "$BUN_INSTALL/bin" ]] && export PATH="$BUN_INSTALL/bin:$PATH"
# pub / shorebird
[[ -d "$HOME/.pub-cache/bin" ]] && export PATH="$PATH:$HOME/.pub-cache/bin"
[[ -d "$HOME/.shorebird/bin" ]] && export PATH="$HOME/.shorebird/bin:$PATH"
# Shell integrations



# config fzf 
# ---- FZF -----

# Set up fzf key bindings and fuzzy completion
eval "$(fzf --zsh)"


# fg="#CBE0F0"
# bg="#011628"
# bg_highlight="#143652"
# purple="#B388FF"
# blue="#06BCE4"
# cyan="#2CF9ED"
#
# export FZF_DEFAULT_OPTS="--color=fg:${fg},bg:${bg},hl:${purple},fg+:${fg},bg+:${bg_highlight},hl+:${purple},info:${blue},prompt:${cyan},pointer:${cyan},marker:${cyan},spinner:${cyan},header:${cyan}"
#
# -- Use fd instead of fzf --

export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"

# Use fd (https://github.com/sharkdp/fd) for listing path candidates.
# - The first argument to the function ($1) is the base path to start traversal
# - See the source code (completion.{bash,zsh}) for the details.
_fzf_compgen_path() {
  fd --hidden --exclude .git . "$1"
}

# Use fd to generate the list for directory completion
_fzf_compgen_dir() {
  fd --type=d --hidden --exclude .git . "$1"
}


show_file_or_dir_preview="if [ -d {} ]; then eza --tree --color=always {} | head -200; else bat -n --color=always --line-range :500 {}; fi"

export FZF_CTRL_T_OPTS="--preview '$show_file_or_dir_preview'"
export FZF_ALT_C_OPTS="--preview 'eza --tree --color=always {} | head -200'"

# Advanced customization of fzf options via _fzf_comprun function
# - The first argument to the function is the name of the command.
# - You should make sure to pass the rest of the arguments to fzf.
_fzf_comprun() {
  local command=$1
  shift

  case "$command" in
    cd)           fzf --preview 'eza --tree --color=always {} | head -200' "$@" ;;
    export|unset) fzf --preview "eval 'echo \${}'"         "$@" ;;
    ssh)          fzf --preview 'dig {}'                   "$@" ;;
    *)            fzf --preview "$show_file_or_dir_preview" "$@" ;;
  esac
}

# ----- Bat (better cat) -----


# ---- Zoxide ----
eval "$(zoxide init --cmd cd zsh)"


## Completion scripts setup. Remove the following line to uninstall
[[ -f "$HOME/.dart-cli-completion/zsh-config.zsh" ]] && . "$HOME/.dart-cli-completion/zsh-config.zsh" || true
## [/Completion]

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Shorebird token conditional activation
# Function to load Shorebird token only when needed
load_shorebird_token() {
    if [[ -z "$SHOREBIRD_TOKEN" ]]; then
        echo "Loading Shorebird token..."
        export SHOREBIRD_TOKEN=$(pass show shorebird/token 2>/dev/null || echo "")
        if [[ -n "$SHOREBIRD_TOKEN" ]]; then
            echo "✅ Shorebird token loaded for this session"
        else
            echo "❌ Failed to load Shorebird token"
            return 1
        fi
    else
        echo "✅ Shorebird token already loaded"
    fi
}

# Alias for easy activation
alias shorebird-auth='load_shorebird_token'

# Wrapper function for shorebird command that auto-loads token
shorebird() {
    if [[ -z "$SHOREBIRD_TOKEN" ]]; then
        echo "🔐 Shorebird token not loaded. Loading now..."
        load_shorebird_token || return 1
    fi
    command shorebird "$@"
}

#THIS MUST BE AT THE END OF THE FILE FOR SDKMAN TO WORK!!!
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"

# Android SDK & JDK
export ANDROID_HOME=/home/sadman/android-sdk
export ANDROID_SDK_ROOT=/home/sadman/android-sdk
export JAVA_HOME=/home/sadman/android-sdk/jdk-17.0.13+11
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"

# opencode
export PATH=/home/sadman/.opencode/bin:$PATH

# podman: force btrfs storage driver (kernel lost overlay module; storage.conf driver line is ignored without the env var)
export CONTAINERS_STORAGE_CONF="$HOME/.config/containers/storage.conf"
export PATH="$HOME/.local/bin:$PATH"
