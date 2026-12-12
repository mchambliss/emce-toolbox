# plugin-path.sh: the path that names the plugin in Codex, which its rules match.

# plugin_link <folder>: keeps $PLUGIN_DATA/current linked to <folder>, the installed
# plugin, whose path changes with each version. Prints the link's path, or <folder>
# when there's no PLUGIN_DATA or the link can't be made.
plugin_link() {
  local link="${PLUGIN_DATA-}/current"
  if [ -n "${PLUGIN_DATA-}" ] && { [ -L "$link" ] || [ ! -e "$link" ]; }; then
    # ln -sfn removes the link before it makes it again, so a session starting
    # then would find none.
    [ "$(readlink "$link" 2> /dev/null)" = "$1" ] || ln -sfn "$1" "$link" 2> /dev/null
    if [ -L "$link" ] && [ "$(readlink "$link")" = "$1" ]; then
      printf '%s\n' "$link"
      return
    fi
  fi
  printf '%s\n' "$1"
}

# needs_quotes <path>: whether a command must quote the path. No rule matches a
# script by a quoted path.
needs_quotes() {
  case $1 in *[!A-Za-z0-9._/-]*) return 0 ;; esac
  return 1
}

# quotes_notice <path>: what a session must know when the plugin's path needs quotes.
quotes_notice() {
  needs_quotes "$1" || return 0
  printf '%s\n' '`<plugin>`'"'"'s path needs quotes in a command, so quote it. No rule matches a
quoted script path, so the plugin'"'"'s scripts stay in the sandbox, and outside
reviews can'"'"'t run.'
}
