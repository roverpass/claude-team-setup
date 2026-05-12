# Roverpass MCP server registration — Windows
# Idempotent: re-running re-registers.

$ErrorActionPreference = "Continue"

function Add-Mcp {
  param([string]$Name, [string[]]$Args)
  claude mcp remove $Name 2>$null | Out-Null
  & claude mcp add $Name @Args
  Write-Host "  ✓ $Name"
}

Write-Host "Registering MCP servers..."

# --- Shared ------------------------------------------------------------------
if ($env:EXA_API_KEY) {
  Add-Mcp "exa" @("--scope", "user", "--env", "EXA_API_KEY=$env:EXA_API_KEY", "--", "npx", "-y", "exa-mcp-server")
}

if ($env:BROWSERBASE_API_KEY -and $env:BROWSERBASE_PROJECT_ID) {
  Add-Mcp "browserbase" @("--scope", "user",
    "--env", "BROWSERBASE_API_KEY=$env:BROWSERBASE_API_KEY",
    "--env", "BROWSERBASE_PROJECT_ID=$env:BROWSERBASE_PROJECT_ID",
    "--", "npx", "-y", "@browserbase/mcp")
}

Add-Mcp "browser-use" @("--scope", "user", "--", "uvx", "browser-use-mcp-server")

# --- Per-user ----------------------------------------------------------------
gh auth status 2>$null
if ($LASTEXITCODE -eq 0) {
  $token = gh auth token
  Add-Mcp "github" @("--scope", "user",
    "--env", "GITHUB_PERSONAL_ACCESS_TOKEN=$token",
    "--", "npx", "-y", "@modelcontextprotocol/server-github")
}

if ($env:COMPOSIO_MCP_URL) {
  Add-Mcp "composio" @("--scope", "user", "--transport", "sse", "--url", $env:COMPOSIO_MCP_URL)
} else {
  Write-Host "  - composio (skipped: no MCP URL)"
}

# Peekaboo intentionally skipped — macOS only.

Write-Host ""
Write-Host "Done. Verify with: claude mcp list"
