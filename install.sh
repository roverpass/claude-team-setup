#!/usr/bin/env bash
# Roverpass Claude Code setup — macOS installer (v1, no Composio yet)
# Designed for non-developers. Installs prereqs from scratch.

set -euo pipefail

REPO_URL="git@github.com:roverpass/claude-team-setup.git"
REPO_HTTPS="https://github.com/roverpass/claude-team-setup.git"
REPO_DIR="${HOME}/code/roverpass-claude-setup"
CLAUDE_DIR="${HOME}/.claude"

bold()  { printf "\n\033[1m▸ %s\033[0m\n" "$*"; }
ok()    { printf "  \033[32m✓\033[0m %s\n" "$*"; }
warn()  { printf "  \033[33m!\033[0m %s\n" "$*"; }

# --- 1. Xcode CLT (gives us git) ---------------------------------------------
bold "Checking developer tools"
if ! xcode-select -p >/dev/null 2>&1; then
  warn "Installing Xcode command-line tools (a dialog will pop up — click Install)"
  xcode-select --install
  echo "  Re-run this script after the install dialog finishes."
  exit 0
fi
ok "Xcode CLT installed"

# --- 2. Homebrew --------------------------------------------------------------
bold "Checking Homebrew"
if ! command -v brew >/dev/null; then
  warn "Installing Homebrew (you may be asked for your Mac password)"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
if [[ -x /opt/homebrew/bin/brew ]]; then eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then eval "$(/usr/local/bin/brew shellenv)"; fi
ok "Homebrew ready"

# --- 3. Tools -----------------------------------------------------------------
bold "Installing required tools"
brew_install() {
  local pkg="$1" cask="${2:-}"
  if [[ -n "$cask" ]]; then
    brew list --cask "$pkg" >/dev/null 2>&1 || brew install --cask "$pkg"
  else
    brew list "$pkg" >/dev/null 2>&1 || brew install "$pkg"
  fi
  ok "$pkg"
}
brew_install node
brew_install gh
brew_install warp cask

# --- 4. Claude Code CLI ------------------------------------------------------
bold "Installing Claude Code"
if ! command -v claude >/dev/null; then
  npm install -g @anthropic-ai/claude-code
fi
ok "claude CLI installed"

# --- 5. Clone or update the shared config repo -------------------------------
bold "Pulling shared Roverpass config"
mkdir -p "$(dirname "$REPO_DIR")"
if [[ -d "$REPO_DIR/.git" ]]; then
  git -C "$REPO_DIR" pull --ff-only --quiet
  ok "Repo updated at $REPO_DIR"
else
  git clone --quiet "$REPO_HTTPS" "$REPO_DIR" || git clone --quiet "$REPO_URL" "$REPO_DIR"
  ok "Repo cloned to $REPO_DIR"
fi

# --- 6. Symlink config into ~/.claude/ ---------------------------------------
bold "Linking Roverpass config into ~/.claude/"
if [[ -d "$CLAUDE_DIR" && ! -L "$CLAUDE_DIR/CLAUDE.md" ]]; then
  BACKUP="${CLAUDE_DIR}.bak.$(date +%Y%m%d-%H%M%S)"
  warn "Backing up existing ~/.claude → ${BACKUP}"
  mv "$CLAUDE_DIR" "$BACKUP"
fi
mkdir -p "$CLAUDE_DIR"
link() { [[ -e "$2" || -L "$2" ]] && rm -rf "$2"; ln -s "$1" "$2"; ok "${2/$HOME/~}"; }
link "$REPO_DIR/claude/CLAUDE.md" "$CLAUDE_DIR/CLAUDE.md"
link "$REPO_DIR/claude/agents"    "$CLAUDE_DIR/agents"
link "$REPO_DIR/claude/commands"  "$CLAUDE_DIR/commands"
link "$REPO_DIR/claude/skills"    "$CLAUDE_DIR/skills"

# --- 7. Auto-update wrapper --------------------------------------------------
bold "Setting up auto-update"
ZSHRC="${HOME}/.zshrc"
WRAPPER_MARK="# >>> roverpass-claude-setup >>>"
if ! grep -q "$WRAPPER_MARK" "$ZSHRC" 2>/dev/null; then
  cat >> "$ZSHRC" <<EOF

${WRAPPER_MARK}
claude() {
  (cd "${REPO_DIR}" && git pull --ff-only --quiet 2>/dev/null) || true
  command claude "\$@"
}
# <<< roverpass-claude-setup <<<
EOF
  ok "Added auto-update wrapper to ~/.zshrc"
else
  ok "Auto-update wrapper already present"
fi

# --- 8. GitHub auth ----------------------------------------------------------
bold "Logging into GitHub"
if ! gh auth status >/dev/null 2>&1; then
  warn "A browser window will open. Sign in with your Roverpass GitHub account."
  gh auth login --web --git-protocol https --hostname github.com
else
  ok "Already logged in as $(gh api user --jq .login)"
fi

# --- 9. Register MCP servers -------------------------------------------------
bold "Registering MCP servers"
bash "$REPO_DIR/mcp/setup.sh"

# --- 10. Done ----------------------------------------------------------------
bold "All set"
echo "  Open Warp (or any terminal) and type:  claude"
echo "  Try asking: 'list my open GitHub issues' or '/help'"
echo
open -a Warp 2>/dev/null || true
