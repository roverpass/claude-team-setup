# Roverpass Claude Setup

The fastest way to get Claude Code on every Roverpass laptop.
Built for the whole company, not just engineers.

## Install (Mac)

Open Terminal (or Warp) and paste:

```bash
curl -fsSL https://setup.roverpass.com/install.sh | bash
```

That's it. The installer will:
1. Install Homebrew, Warp, Node, and `claude` (skips if already installed)
2. Log you into GitHub (`gh auth login`)
3. Open the Composio dashboard so you can connect Gmail, Asana, etc.
4. Symlink the shared Roverpass config into `~/.claude/`
5. Open Warp ready to go

When it's done, type `claude` in Warp and you're live.

## Install (Windows)

PowerShell:

```powershell
irm https://setup.roverpass.com/install.ps1 | iex
```

Same flow, native Windows (no WSL needed). One caveat: macOS-only tools (Peekaboo) aren't available — you'll be steered to browser-based equivalents instead.

## What you get out of the box

- A `claude` command you can run in any folder
- Pre-connected tools: GitHub, Gmail, Google Calendar, Google Drive, Asana, Slack, plus web research and browser automation
- Slash commands the whole company shares (`/draft-reply`, `/customer-lookup`, etc. — list grows)
- Roverpass-specific conventions baked into Claude's instructions so it talks like us

## Updates are automatic

Every time you run `claude`, the wrapper silently pulls the latest version of the shared config. New slash command added Monday? You have it Tuesday. You never run a git command.

## I need help

Slack `#claude-help` or DM Ravi.

---

## For maintainers

### Repo layout

```
claude/
  CLAUDE.md           # global Roverpass instructions for Claude
  agents/             # subagents loaded automatically
  commands/           # slash commands (e.g. /draft-reply.md)
  skills/             # skills
mcp/
  setup.sh            # Mac MCP server registration
  setup.ps1           # Windows MCP server registration
install.sh            # Mac bootstrap
install.ps1           # Windows bootstrap
update.sh             # silent auto-pull, called by the claude() wrapper
managed-settings.template.json   # MDM-pushed locked-down settings
```

### Shipping an update

```bash
cd ~/projects/roverpass-claude-setup
# edit a file
git commit -am "add /weekly-report command"
git push
```

Everyone gets it on their next `claude` invocation.

### Adding a new slash command

Drop a `.md` file in `claude/commands/` with frontmatter (`description`, `allowed-tools`) and the prompt body. Push. Done.

### Locked-down settings

`managed-settings.template.json` is pushed via MDM (Kandji/Jamf) to `/Library/Application Support/ClaudeCode/managed-settings.json` on Macs (and the Windows equivalent). It enforces non-negotiables: no `--dangerously-skip-permissions`, no destructive shell commands, no MCPs outside the allow-list.

### Secrets

- **Shared keys** (Exa, Browserbase, Slack-via-Alfred) are fetched at install time from a private endpoint gated on `@roverpass.com` Google login.
- **Per-user OAuth** for Gmail/Asana/etc. is handled by Composio — users OAuth once at `app.composio.dev`.
- **GitHub** uses `gh auth login` (browser OAuth).
- Nothing sensitive lives in this repo.
