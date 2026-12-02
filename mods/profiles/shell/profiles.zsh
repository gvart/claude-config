# Claude Code profiles: runs claude under the profile picked with /profile,
# relaunching it whenever a session asks to switch. Installed by /profile-setup.

# Keep a profile's shared items linked to ~/.claude (same list as SHARED in hooks/register.tsx).
# Claude can replace a link with a real file or folder (a settings save, a skills sync), and the
# profile then silently loses the shared setup. Missing links are added; replaced ones are backed
# up and relinked. This runs before Claude starts, so it works even when the plugin can't load.
_claude_profile_link() {
  local dir=$1 base=$HOME/.claude item own shared backup= bucket merged
  for item in CLAUDE.md settings.json keybindings.json skills agents commands plugins dev-mods; do
    shared=$base/$item own=$dir/$item
    [[ -e $shared ]] || continue
    [[ -L $own && ${own:A} == ${shared:A} ]] && continue
    if [[ -e $own || -L $own ]]; then
      [[ -n $backup ]] || { backup=$dir/backups/relinked-$(date +%Y%m%d-%H%M%S); mkdir -p $backup; }
      # Synced skills/plugins sit in per-account buckets: copy this account's into the shared folder
      if [[ -d $own/synced && ! -L $own ]]; then
        mkdir -p $base/$item/synced
        for bucket in $own/synced/*(DN); do
          [[ -e $base/$item/synced/$bucket:t ]] || cp -a $bucket $base/$item/synced/
        done
      fi
      # Settings saved into the profile's own copy become profile overrides instead of being lost
      if [[ $item == settings.json && -f $own && ! -L $own ]] && (( $+commands[jq] )); then
        merged=$dir/profile-settings.json.tmp
        jq -n --slurpfile own $own --slurpfile shared $base/settings.json --slurpfile prof $dir/profile-settings.json \
          '$prof[0] + ($own[0] | with_entries(select(.value != $shared[0][.key])))' >| $merged 2>/dev/null \
          && mv $merged $dir/profile-settings.json || rm -f $merged
      fi
      mv $own $backup/
    fi
    ln -s $base/$item $own
  done
  [[ -n $backup ]] && print -u2 "profiles: relinked the shared setup in $dir (old copies in $backup)"
  return 0
}

claude() {
  local home=$HOME/.claude-profiles profile=default switched=
  local next=$home/.next-$$
  local -a args=("$@")
  while true; do
    rm -f $next
    if [[ $profile == default ]]; then
      CLAUDE_PROFILE=default CLAUDE_PROFILE_NEXT=$next CLAUDE_PROFILE_SWITCHED=$switched \
        command claude "${args[@]}"
    else
      [[ -d $home/$profile ]] && _claude_profile_link $home/$profile
      # MCP servers live in ~/.claude.json next to the login, so they can't be linked:
      # pass default's user-scope and this folder's local-scope servers in at launch instead
      local -a mcp=()
      local shared=$home/$profile/.shared-mcp.json
      if (( $+commands[jq] )) && jq --arg dir $PWD \
        '{mcpServers: ((.mcpServers // {}) + (.projects[$dir].mcpServers // {}))}' \
        $HOME/.claude.json >| $shared 2>/dev/null; then
        mcp=(--mcp-config $shared)
      fi
      CLAUDE_PROFILE=$profile CLAUDE_PROFILE_NEXT=$next CLAUDE_PROFILE_SWITCHED=$switched \
        CLAUDE_CONFIG_DIR=$home/$profile \
        command claude --settings $home/$profile/profile-settings.json "${mcp[@]}" "${args[@]}"
    fi
    [[ -s $next ]] || break  # empty or missing: a normal quit, not a switch
    printf '\e[H\e[2J\e[3J'  # clear the screen and scrollback before the next profile starts
    profile=$(<$next)
    switched=1
    args=()
  done
  rm -f $next
}
