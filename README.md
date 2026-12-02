# claude-session-usage

A Quickshell bar widget (for the [illogical-impulse](https://github.com/end-4/dots-hyprland) Hyprland dotfiles) that shows how much of your Claude plan you have used.

- One ring per Claude Code account, showing the **5-hour session** usage as a percentage. The ring turns red at 80%.
- **Hover** over the rings to see the session %, the weekly %, the Opus/Sonnet weekly split when your plan reports one, and how long until each limit resets.
- **Click** to refresh now. Otherwise it refreshes every 3 minutes.

## Requirements

- Hyprland with Quickshell running the `ii` config (`~/.config/quickshell/ii`)
- `/usr/bin/python3` (uses only the standard library)
- Claude Code logged in at least once for each account

## Install

```sh
cd ~/projects/claude-session-usage
./install.sh
```

Quickshell reloads automatically; the rings appear right after the RAM/CPU indicators.

Install does two things:

1. It copies three files into your Quickshell config:
   - `services/ClaudeUsage.qml`
   - `modules/ii/bar/ClaudeUsageIndicator.qml`
   - `modules/ii/bar/ClaudeUsagePopup.qml`
2. It adds one line to `modules/ii/bar/BarContent.qml`:
   ```qml
   ClaudeUsageIndicator {} // claude-session-usage
   ```

You can run it again at any time; it never adds the line twice.

## Uninstall

```sh
./install.sh uninstall
```

This deletes the three copied files and removes only the line marked `// claude-session-usage`, leaving `BarContent.qml` exactly as it was before installing.

## Check what is installed

```sh
./install.sh status
```

## After updating your dotfiles

If a dotfiles update overwrites `BarContent.qml`, the widget disappears from the bar. Run `./install.sh` again to put it back.

## Making changes

Edit the files in this project, not the installed copies, then run `./install.sh` again:

| File | What it is |
|---|---|
| `claude_usage.py` | Fetches usage for every account and prints JSON |
| `quickshell/ClaudeUsage.qml` | Service: runs the script on a timer and holds the data (refresh interval: `updateInterval`) |
| `quickshell/ClaudeUsageIndicator.qml` | The rings in the bar |
| `quickshell/ClaudeUsagePopup.qml` | The hover popup |
| `install.sh` | Install / uninstall / status |

The installed service runs `claude_usage.py` from this folder. If you move the project, run `./install.sh` again from the new location.

If your Quickshell config is somewhere else, set `QS_CONFIG`:

```sh
QS_CONFIG=/path/to/quickshell/ii ./install.sh
```

## Accounts

The script finds accounts on its own: every `~/.claude-<name>/.credentials.json` becomes an account called `<name>`. For example, `~/.claude-work` becomes `work` (briefcase icon) and `~/.claude-personal` becomes `personal` (person icon). This matches aliases like:

```sh
alias claude-work='CLAUDE_CONFIG_DIR=~/.claude-work claude'
alias claude-personal='CLAUDE_CONFIG_DIR=~/.claude-personal claude'
```

To choose the accounts yourself, set `CLAUDE_USAGE_ACCOUNTS`:

```sh
CLAUDE_USAGE_ACCOUNTS="work:~/.claude-work,personal:~/.claude-personal"
```

Quickshell does not read your shell config, so a variable set in `.zshrc` will not reach the widget. Set it in your Hyprland config with `env = CLAUDE_USAGE_ACCOUNTS,...` instead.

## Test the script

```sh
python3 claude_usage.py
```

Each account should show `"ok": true`.

## Troubleshooting

- **Cloud-off icon or `token expired`:** the login token expired. Run that account's command once (e.g. `claude-work`); Claude Code refreshes the token, and the widget picks it up on the next refresh.
- **`HTTP 401` / `HTTP 403`:** log in again with `/login` inside that Claude Code account.
- **No rings at all:** run `./install.sh status`, then look for errors with `qs log -c ii | grep -i claude`.
- **Screenshot of the hover popup:** a region selector moves the mouse and closes the popup. Take a delayed full-screen shot instead: `sleep 3; grim ~/Pictures/claude-hover.png`, then hover over the rings during the 3 seconds.

## How it works

The script reads the OAuth token Claude Code stores in each account's `.credentials.json` and calls the same usage endpoint that Claude Code's `/usage` command uses (`https://api.anthropic.com/api/oauth/usage`). It never prints, refreshes or changes the token. This endpoint is not officially documented, so it may change.
