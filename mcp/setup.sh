#!/usr/bin/env bash
# Register Roverpass MCP servers — v1 (no Composio yet).
# Idempotent.
set -euo pipefail

add() {
  local name="$1"; shift
  claude mcp remove "$name" 2>/dev/null || true
  claude mcp add "$name" "$@"
  echo "  ✓ $name"
}

echo "Registering MCP servers..."

# Web research
add exa --scope user -- npx -y exa-mcp-server

# GitHub — uses the token from `gh auth login`
if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  GH_TOKEN="$(gh auth token)"
  add github --scope user \
    --env "GITHUB_PERSONAL_ACCESS_TOKEN=${GH_TOKEN}" \
    -- npx -y @modelcontextprotocol/server-github
fi

# Browser automation by intent
add browser-use --scope user -- uvx browser-use-mcp-server

# Native macOS UI (Mac only)
if [[ "$(uname)" == "Darwin" ]]; then
  add peekaboo --scope user -- npx -y @steipete/peekaboo-mcp
fi

echo
echo "Done. Verify with: claude mcp list"
