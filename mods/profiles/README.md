# Profiles

Several Claude accounts on one machine (personal, work, another subscription), all sharing your `CLAUDE.md`, settings, skills, agents, plugins, mods and MCP servers. Each profile keeps its own login and history.

![Creating a profile, switching with the picker and by name, and deleting a profile](demo.gif)

## Install

```
/plugin install profiles --marketplace gvart/claude-config
/profile-setup
```

`/profile-setup` adds `source "$HOME/.claude-profiles/profiles.zsh"` to `~/.zshrc`; switching needs it, since a plugin can't restart Claude. Open a new terminal tab afterwards.

## Commands

| Command | |
| --- | --- |
| `/profile` | Pick a profile to switch to; Claude restarts under it |
| `/profile <name>` | Switch by name |
| `/profile-new <name> [ENV=value ...]` | Create a profile; it asks you to log in on first launch |
| `/profile-edit <name> [ENV=value \| ENV=] [--color=<color>]` | Show or change its own env (secrets masked) and label color |
| `/profile-delete <name>` | Delete it after a confirmation |

## How it works

- `~/.claude` is the `default` profile. Others live in `~/.claude-profiles/<name>/`, which links to everything shared in `~/.claude` and keeps its own login and history.
- A profile's own settings, such as env or `model`, go in its `profile-settings.json`, loaded on top of the shared ones.
- Before each launch of a profile, the shell helper checks its links. A missing one is added. One that Claude replaced with a real file or folder (a settings save, a skills sync) is moved to `backups/relinked-<time>/` and linked again. This account's synced skills and plugins are copied into the shared folders, and settings that differ from the shared ones are kept in `profile-settings.json`.
- MCP servers are kept in `~/.claude.json` beside the login, so they aren't linked: on a switch the helper passes the default profile's user-scope servers, plus local-scope ones for the current folder, with `--mcp-config` (needs `jq`). Add servers on `default`, which is where `claude mcp add` in a terminal goes anyway.
- On a switch the shell helper restarts Claude with `CLAUDE_CONFIG_DIR` set to the profile's folder: the [documented way](https://code.claude.com/docs/en/authentication.md) to stay signed in to several accounts.

## Limitations

- Switching only works for Claude started from zsh through the helper, not from the desktop app or an IDE extension. Every launch starts on `default`.
- Conversations don't carry across profiles.
- Deleting a profile may leave its saved login in the macOS Keychain. Run `/logout` in that profile first to remove it.
- A Console sign-in without an API key is stored outside the config folder, so profiles don't keep those apart.
- Env values in `profile-settings.json` are plain text.

## Uninstall

Remove the `source` line from `~/.zshrc`, delete `~/.claude-profiles/`, then `/plugin uninstall profiles@gvart`. `~/.claude` is left as it was.
