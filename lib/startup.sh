# startup.sh: startup_text, for the hooks that print the startup text.

# startup_text <root> <file>...: prints each file under <root> that it can read,
# with @ROOT@ filled in with <root>, and a blank line after each.
startup_text() {
  local root=$1 file text
  shift
  # Without this, bash 5.2 and later replace an & in the path with @ROOT@.
  shopt -u patsub_replacement 2> /dev/null
  for file in "$@"; do
    [ -r "$root/$file" ] || continue
    text=$(< "$root/$file")
    printf '%s\n\n' "${text//@ROOT@/$root}"
  done
}
