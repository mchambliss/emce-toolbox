# disk.sh: reads `df -Pk` output and formats the low-disk-space note.

DISK_THRESHOLD=15

# disk_space: reads `df -Pk` output on stdin and prints `<free KiB> <total KiB>`,
# where free is Available and total is Used + Available, or nothing.
disk_space() {
  local line word prev1="" prev2="" first=1
  local -a words
  while IFS= read -r line || [ -n "$line" ]; do
    if [ "$first" -eq 1 ]; then
      first=0
      continue
    fi
    words=()
    IFS=$' \t' read -r -a words <<< "$line"
    for word in ${words[@]+"${words[@]}"}; do
      case "$word" in
        *%)
          case "${word%\%}" in '' | *[!0-9]*) ;; *)
            case "$prev2" in '' | *[!0-9]*) ;; *)
              case "$prev1" in '' | *[!0-9]*) ;; *)
                printf '%s %s\n' "$((10#$prev1))" "$((10#$prev2 + 10#$prev1))"
                return 0 ;;
              esac ;;
            esac ;;
          esac ;;
      esac
      prev2=$prev1
      prev1=$word
    done
  done
  return 0
}

# disk_note <free KiB> <total KiB>: prints the low-disk-space note when free
# space is below DISK_THRESHOLD percent, or nothing.
disk_note() {
  local free total pct tenths gb
  [ "$#" -eq 2 ] || return 0
  case "$1" in '' | *[!0-9]*) return 0 ;; esac
  case "$2" in '' | *[!0-9]*) return 0 ;; esac
  free=$((10#$1))
  total=$((10#$2))
  [ "$total" -gt 0 ] || return 0
  [ "$((free * 100))" -lt "$((DISK_THRESHOLD * total))" ] || return 0
  pct=$((free * 100 / total))
  tenths=$((free * 10 / 1048576))
  gb="$((tenths / 10)).$((tenths % 10))"
  printf 'Disk space is low on this machine: free disk space is down to %s%% (%s GB free). If you are talking with the owner, open your first reply with the note below, then go on with the request. Ignore this if the request is to run machine-cleanup, or if no person is in this session: a subagent, a reviewer, or a session a script started.\n\nBefore I begin: free disk space is down to %s%% (%s GB free). You may want to run machine-cleanup in another session first, with this prompt: `Run machine-cleanup.`\n' \
    "$pct" "$gb" "$pct" "$gb"
}
