#!/bin/bash

DOTFILES_URI=${DOTFILES_URI:-https://github.com/julianpoy/dotfiles}

retry() {
  local delay=1
  until "$@"; do
    if [ "$delay" -gt 64 ]; then
      return 1
    fi
    echo "Retrying in ${delay}s: $*" >&2
    sleep "$delay"
    delay=$((delay * 2))
  done
}

export npm_config_fetch_retries=7

retry brew install fish jq btop python pynvim ripgrep fd neovim tree-sitter-cli tmux imagemagick

# Fish
sudo chsh -s /usr/bin/fish $USER
retry fish -c "curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/HEAD/functions/fisher.fish | source && fisher install jorgebucaran/fisher"
retry fish -c "fisher install oh-my-fish/theme-bobthefish"
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/fish-aliases.sh -o /tmp/fish-aliases.sh
fish -c "fish /tmp/fish-aliases.sh"

# NVM
retry fish -c "fisher install jorgebucaran/nvm.fish"
fish -c "set --universal nvm_default_packages nx neovim typescript"
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/nvmInstallVersion.sh -o /tmp/nvmInstallVersion.sh
retry fish /tmp/nvmInstallVersion.sh v26.15.1

# NeoVim
git config --global core.editor "nvim"
mkdir -p $HOME/.config/nvim
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/init.lua -o $HOME/.config/nvim/init.lua

# Tmux config
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/.tmux.conf -o $HOME/.tmux.conf

# diff-webui
mkdir -p $HOME/.local/bin
curl -fsSL --retry 7 https://github.com/julianpoy/diff-webui/releases/latest/download/diff-webui-darwin-arm64.tar.gz | tar -xz -C $HOME/.local/bin diff-webui
chmod +x $HOME/.local/bin/diff-webui
fish -c "fish_add_path $HOME/.local/bin"

# Claude config
mkdir -p $HOME/.claude/output-styles $HOME/.claude/skills/review-changes $HOME/.claude/skills/grill-me $HOME/.claude/hooks
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/settings.json -o $HOME/.claude/settings.json
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/CLAUDE.md -o $HOME/.claude/CLAUDE.md
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/output-styles/plainspoken.md -o $HOME/.claude/output-styles/plainspoken.md
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/hooks/name-session.sh -o $HOME/.claude/hooks/name-session.sh
chmod +x $HOME/.claude/hooks/name-session.sh
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/skills/review-changes/SKILL.md -o $HOME/.claude/skills/review-changes/SKILL.md
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/skills/grill-me/SKILL.md -o $HOME/.claude/skills/grill-me/SKILL.md
mkdir -p $HOME/.claude/skills/quiet-when-seen/.claude-plugin $HOME/.claude/skills/quiet-when-seen/hooks
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/skills/quiet-when-seen/.claude-plugin/plugin.json -o $HOME/.claude/skills/quiet-when-seen/.claude-plugin/plugin.json
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/skills/quiet-when-seen/hooks/hooks.json -o $HOME/.claude/skills/quiet-when-seen/hooks/hooks.json
curl -fsSL --retry 7 $DOTFILES_URI/raw/master/claude/skills/quiet-when-seen/hooks/register.ts -o $HOME/.claude/skills/quiet-when-seen/hooks/register.ts
retry claude plugin marketplace add SergioGhisler/cc-inline-images-mod
retry claude plugin install inline-images@cc-inline-images-mod

# Git config
git config --global --replace-all --bool push.autoSetupRemote true
