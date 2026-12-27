#!/bin/bash

set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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

sudo apt-get install -y -o Acquire::Retries=7 \
  curl gcc jq zip unzip btop tmux vim python3 python3-pip \
  python3-pynvim \
  fish fonts-powerline \
  ripgrep fd-find \
  inotify-tools \
  imagemagick \
  gh gpg

sudo apt-get install -y -o Acquire::Retries=7 netcat || sudo apt-get install -y -o Acquire::Retries=7 netcat-openbsd

# Fish
sudo chsh -s /usr/bin/fish "$USER"
retry fish -c "curl -fsSL https://raw.githubusercontent.com/jorgebucaran/fisher/HEAD/functions/fisher.fish | source && fisher install jorgebucaran/fisher"
retry fish -c "fisher install oh-my-fish/theme-bobthefish"
fish -c "fish \"$DOTFILES_DIR/fish-aliases.sh\""
fish -c "function fish_user_key_bindings; bind ctrl-h backward-kill-word; end; funcsave fish_user_key_bindings"

# NVM
retry fish -c "fisher install jorgebucaran/nvm.fish"
fish -c "set --universal nvm_default_packages nx neovim typescript tsx"
retry $DOTFILES_DIR/nvmInstallVersion.sh v26.15.1

# NeoVim
sudo rm -rf ~/.neovim-bin
mkdir ~/.neovim-bin
curl -fsSL --retry 7 https://github.com/neovim/neovim/releases/download/v0.12.7/nvim-linux-x86_64.tar.gz -o ~/.neovim-bin/nvim-linux-x86_64.tar.gz
sudo tar -C ~/.neovim-bin -xzf ~/.neovim-bin/nvim-linux-x86_64.tar.gz
rm -f ~/.neovim-bin/nvim-linux-x86_64.tar.gz
fish -c "alias vim='~/.neovim-bin/nvim-linux-x86_64/bin/nvim' && funcsave vim"
fish -c "alias nvim='~/.neovim-bin/nvim-linux-x86_64/bin/nvim' && funcsave nvim"
git config --global core.editor "~/.neovim-bin/nvim-linux-x86_64/bin/nvim"
mkdir -p ~/.local/bin
curl -fsSL --retry 7 https://github.com/tree-sitter/tree-sitter/releases/download/v0.27.2/tree-sitter-linux-x64.gz | gunzip > ~/.local/bin/tree-sitter
chmod +x ~/.local/bin/tree-sitter

# diff-webui
curl -fsSL --retry 7 https://github.com/julianpoy/diff-webui/releases/download/v0.2.0/diff-webui-linux-x64.tar.gz | tar -xz -C ~/.local/bin diff-webui
chmod +x ~/.local/bin/diff-webui

mkdir -p "$HOME/.config/nvim"
ln -sf "$DOTFILES_DIR/init.lua" "$HOME/.config/nvim/init.lua"

# Tmux config
ln -sf "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf"
ln -sf "$DOTFILES_DIR/tmux-5522" "$HOME/.local/bin/tmux-5522"
fish -c "alias tmux='~/.local/bin/tmux-5522' && funcsave tmux"

# Claude config
retry bash -o pipefail -c "curl -fsSL https://claude.ai/install.sh | bash"
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.config/fish/config.fish
mkdir -p "$HOME/.claude/output-styles" "$HOME/.claude/skills" "$HOME/.claude/hooks"
ln -sf "$DOTFILES_DIR/claude/settings.json" "$HOME/.claude/settings.json"
ln -sf "$DOTFILES_DIR/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
ln -sf "$DOTFILES_DIR/claude/output-styles/plainspoken.md" "$HOME/.claude/output-styles/plainspoken.md"
ln -sf "$DOTFILES_DIR/claude/hooks/name-session.sh" "$HOME/.claude/hooks/name-session.sh"
for src in "$DOTFILES_DIR"/claude/skills/*/; do
  src="${src%/}"
  target="$HOME/.claude/skills/$(basename "$src")"
  if [ -d "$target" ] && [ ! -L "$target" ]; then
    rm -rf "$target"
  fi
  ln -sfn "$src" "$target"
done
retry "$HOME/.local/bin/claude" plugin marketplace add SergioGhisler/cc-inline-images-mod
retry "$HOME/.local/bin/claude" plugin install inline-images@cc-inline-images-mod

# Git config
git config --global --replace-all --bool push.autoSetupRemote true

# Run local install.sh for machine-local config if exists
if [ -f ~/install.sh ]; then
  bash ~/install.sh
fi

