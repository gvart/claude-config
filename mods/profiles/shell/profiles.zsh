# Claude Code profiles: runs claude under the profile picked with /profile,
# relaunching it whenever a session asks to switch. Installed by /profile-setup.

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
