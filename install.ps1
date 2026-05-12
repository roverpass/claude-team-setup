# Roverpass Claude Code setup — Windows installer
# Designed for non-developers. Installs prereqs from scratch.
# STATUS: stub — flesh out after Mac flow is proven.

$ErrorActionPreference = "Stop"

$RepoUrl    = "https://github.com/roverpass/claude-team-setup.git"
$RepoDir    = "$env:USERPROFILE\code\roverpass-claude-setup"
$ClaudeDir  = "$env:USERPROFILE\.claude"
$SharedEnv  = "https://setup.roverpass.com/shared.env"
$ComposioUrl = "https://app.composio.dev/"

function Bold($msg)  { Write-Host "`n▸ $msg" -ForegroundColor Cyan }
function Ok($msg)    { Write-Host "  ✓ $msg" -ForegroundColor Green }
function Warn($msg)  { Write-Host "  ! $msg" -ForegroundColor Yellow }

# --- 1. winget ----------------------------------------------------------------
Bold "Checking winget"
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Warn "winget not found. Install 'App Installer' from the Microsoft Store, then re-run."
  exit 1
}
Ok "winget ready"

# --- 2. Required packages -----------------------------------------------------
Bold "Installing required tools"
$packages = @(
  "OpenJS.NodeJS.LTS",
  "GitHub.cli",
  "Git.Git",
  "Warp.Warp",
  "jqlang.jq"
)
foreach ($pkg in $packages) {
  winget list --id $pkg --exact 2>$null | Out-Null
  if ($LASTEXITCODE -ne 0) {
    winget install --id $pkg --silent --accept-source-agreements --accept-package-agreements
  }
  Ok $pkg
}

# --- 3. Claude Code CLI -------------------------------------------------------
Bold "Installing Claude Code"
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) {
  npm install -g "@anthropic-ai/claude-code"
}
Ok "claude CLI installed"

# --- 4. Clone shared config ---------------------------------------------------
Bold "Pulling shared Roverpass config"
New-Item -ItemType Directory -Force -Path (Split-Path $RepoDir) | Out-Null
if (Test-Path "$RepoDir\.git") {
  git -C $RepoDir pull --ff-only --quiet
} else {
  git clone --quiet $RepoUrl $RepoDir
}
Ok "Repo at $RepoDir"

# --- 5. Symlink config into ~/.claude/ ---------------------------------------
# NOTE: requires Developer Mode enabled (Settings → Privacy & Security → For Developers)
#       or running PowerShell as Admin.
Bold "Linking config into $ClaudeDir"
if (-not (Test-Path $ClaudeDir)) { New-Item -ItemType Directory -Path $ClaudeDir | Out-Null }

function Link($src, $dst) {
  if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
  New-Item -ItemType SymbolicLink -Path $dst -Target $src | Out-Null
  Ok ($dst -replace [regex]::Escape($env:USERPROFILE), "~")
}
Link "$RepoDir\claude\CLAUDE.md" "$ClaudeDir\CLAUDE.md"
Link "$RepoDir\claude\agents"    "$ClaudeDir\agents"
Link "$RepoDir\claude\commands"  "$ClaudeDir\commands"
Link "$RepoDir\claude\skills"    "$ClaudeDir\skills"

# --- 6. GitHub auth -----------------------------------------------------------
Bold "Logging into GitHub"
gh auth status 2>$null
if ($LASTEXITCODE -ne 0) {
  gh auth login --web --git-protocol https --hostname github.com
}
Ok "GitHub authenticated"

# --- 7. Composio --------------------------------------------------------------
Bold "Connecting your accounts via Composio"
Start-Process $ComposioUrl
$ComposioMcpUrl = Read-Host "  Paste your Composio MCP URL (Enter to skip)"
$env:COMPOSIO_MCP_URL = $ComposioMcpUrl

# --- 8. Shared keys -----------------------------------------------------------
Bold "Fetching shared keys"
try {
  Invoke-WebRequest -Uri $SharedEnv -OutFile "$ClaudeDir\shared.env" -UseBasicParsing
  Ok "Shared keys saved"
  Get-Content "$ClaudeDir\shared.env" | ForEach-Object {
    if ($_ -match "^\s*([^#=][^=]*)=(.*)$") {
      [Environment]::SetEnvironmentVariable($matches[1].Trim(), $matches[2].Trim(), "Process")
    }
  }
} catch {
  Warn "Couldn't fetch shared keys. Ping #claude-help."
}

# --- 9. Register MCP servers --------------------------------------------------
Bold "Registering MCP servers"
& "$RepoDir\mcp\setup.ps1"

# --- 10. Done -----------------------------------------------------------------
Bold "All set"
Write-Host "  Open Warp and type:  claude"
Start-Process "warp://"
