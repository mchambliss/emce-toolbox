# outside-review.sh: runs one review by another harness's reviewer. A script sets
# REVIEWER to the reviewer's name, sources this, defines these functions, and
# calls outside_review "$@":
#   reviewer_check                         fails unless the reviewer can run
#   reviewer_run <prompt> <conversation>   runs one review, and prints the
#                                          reviewer's JSON
#   reviewer_reply <json file>             takes the conversation and the review
#                                          out of it, or fails
# To fail, the first and the last call result or the functions below. All three
# run in TOP, the top of the working tree. They may read COMMON, the git common
# directory, and OUT, the file the review goes to. Either may be "". LOG is the
# file that holds what reviewer_run wrote to stderr.
#
# A review-check sources it too, for result.

LOG=""

# result <line>: prints the line, appends it to $LOG once the run has opened it,
# and exits 0 for "ok…" or 1.
result() {
  printf '%s\n' "$1"
  if [ -n "$LOG" ]; then
    { printf '%s\n' "$1" >&5; } 2> /dev/null
  fi
  case "$1" in
    ok*) exit 0 ;;
    *) exit 1 ;;
  esac
}

# last_line: the last non-blank line of stdin.
last_line() {
  grep -v '^[[:space:]]*$' | tail -n 1
}

# sandbox_check <command>...: fails unless a sandbox can start. The command
# starts one on Linux.
sandbox_check() {
  local err
  case "$(uname)" in
    Darwin) set -- /usr/bin/sandbox-exec -p '(version 1)(allow default)' /usr/bin/true ;;
    Linux) ;;
    *) result "fail sandbox unavailable: not macOS or Linux" ;;
  esac
  command -v "$1" > /dev/null 2>&1 || result "fail sandbox unavailable: no $1"
  if ! err=$("$@" 2>&1 > /dev/null); then
    result "fail sandbox unavailable: $(printf '%s\n' "$err" | head -n 1)"
  fi
}

# one_object <reply>: whether it is one JSON object, and nothing else.
one_object() {
  printf '%s\n' "$1" | jq -se 'length == 1 and (.[0] | type == "object")' > /dev/null 2>&1
}

# reply_error <reply> <jq filter>: prints the first line of the error that the
# filter finds in the JSON, or else the log's last line.
reply_error() {
  local error=""
  ! one_object "$1" || error=$(printf '%s\n' "$1" | jq -r "$2 | strings" | head -n 1)
  [ -n "$error" ] || error=$(last_line < "$LOG")
  printf '%s\n' "$error"
}

# reply_ran <reply> <error>: fails unless the reviewer exited 0 and printed
# one JSON object.
reply_ran() {
  [ "$EXITED" -eq 0 ] || result "fail $REVIEWER exited $EXITED: $2"
  one_object "$1" || result "fail bad $REVIEWER output: not JSON"
}

# reply_take <reply> <conversation> <review> <jq filter>: ends the run with
# the conversation and the review in those fields, or fails. The filter finds the
# names of what the reviewer was refused.
reply_take() {
  local id denied
  id=$(printf '%s\n' "$1" | jq -r ".$2 | strings")
  [ -n "$id" ] || result "fail bad $REVIEWER output: no $2"
  [ -z "$RESUME" ] || [ "$id" = "$RESUME" ] || result "fail conversation $RESUME not resumed: got $id"
  if ! printf '%s\n' "$1" | jq -e ".$3"' | strings | test("\\S")' > /dev/null 2>&1; then
    denied=$(printf '%s\n' "$1" | jq -r "[$4"' | strings | select(test("\\S"))]
      | reduce .[] as $a ([]; if index([$a]) then . else . + [$a] end) | join(", ")' 2> /dev/null)
    [ -z "$denied" ] || result "fail denied $denied"
    result "fail empty review"
  fi
  printf '%s\n' "$1" | jq -r ".$3" >&3 2> /dev/null || result "fail cannot read or write $OUT"
  result "ok conversation=$id"
}

# in_toolbox [<folder>]: whether the folder, or else the working folder, with
# links resolved, is in the .toolbox/ folder of TOP itself, not one that a link
# there leads to. /bin/pwd asks the system, where bash's pwd would trust $PWD.
in_toolbox() {
  local dir
  dir=$({ [ "$#" -eq 0 ] || CDPATH='' cd -P -- "$1"; } 2> /dev/null && /bin/pwd -P) || return 1
  case "$dir/" in "$TOP/.toolbox/"*) return 0 ;; esac
  return 1
}

# review_name <file>: whether its name is as the plugins name a review, a word,
# a hyphen, a number and .md, so that no other file in .toolbox/ is replaced.
review_name() {
  local stem=${1##*/}
  stem=${stem%.md}
  case "${stem%%-*}" in '' | *[!abcdefghijklmnopqrstuvwxyz]*) return 1 ;; esac
  case "${stem#*-}" in '' | *[!0123456789]*) return 1 ;; esac
}

# out_check <file>...: fails unless the review's files are in TOP's .toolbox/,
# named as a review, and none is a link. A rule may run a review outside the
# sandbox, in any repository.
out_check() {
  local f
  review_name "$1" && in_toolbox "$(dirname -- "$1")" || result "fail --out must be in $TOP/.toolbox/"
  for f in "$@"; do
    [ ! -L "$f" ] || result "fail --out must be in $TOP/.toolbox/"
  done
}

# open_outputs <file>...: opens the review's three files as descriptors 3, 4 and
# 5, from inside their folder once it passes the check, as a sandboxed command
# could swap in a link meanwhile. Under noclobber a link put back fails the open.
open_outputs() {
  CDPATH='' cd -P -- "$(dirname -- "$1")" 2> /dev/null || result "fail cannot read or write $1"
  in_toolbox || result "fail --out must be in $TOP/.toolbox/"
  rm -f -- "${1##*/}" "${2##*/}" "${3##*/}" 2> /dev/null
  set -C
  { exec 3> "${1##*/}"; } 2> /dev/null || result "fail cannot read or write $1"
  { exec 4> "${2##*/}"; } 2> /dev/null || result "fail cannot read or write $2"
  { exec 5> "${3##*/}"; } 2> /dev/null || result "fail cannot read or write $3"
  set +C
  cd "$TOP" || result "fail cannot read or write $TOP"
}

outside_review() {
  local usage="usage: $REVIEWER-review --check | --prompt <file> --out <file>.md [--resume <conversation>]"
  local check=no prompt="" json="" log="" f d
  OUT=""
  RESUME=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --check)
        check=yes
        shift
        ;;
      --prompt | --out | --resume)
        [ "$#" -ge 2 ] || result "fail $usage"
        case "$1" in
          --prompt) prompt=$2 ;;
          --out) OUT=$2 ;;
          --resume) RESUME=$2 ;;
        esac
        shift 2
        ;;
      *) result "fail $usage" ;;
    esac
  done

  if [ "$check" = yes ]; then
    [ -z "$prompt$OUT$RESUME" ] || result "fail $usage"
  else
    [ -n "$prompt" ] && [ -n "$OUT" ] || result "fail $usage"
    case "$OUT" in *.md) ;; *) result "fail $usage" ;; esac
    case "$prompt" in /*) ;; *) prompt="$PWD/$prompt" ;; esac
    case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac
    json="${OUT%.md}.json"
    log="${OUT%.md}.log"
    for f in "$OUT" "$json" "$log"; do
      [ ! "$prompt" -ef "$f" ] || result "fail $usage"
    done
  fi

  COMMON=""
  if TOP=$(git rev-parse --show-toplevel 2> /dev/null) && cd "$TOP" 2> /dev/null; then
    COMMON=$(git rev-parse --path-format=absolute --git-common-dir 2> /dev/null)
  fi
  TOP=$(pwd -P)

  if [ "$check" = no ]; then
    [ -f "$prompt" ] && [ -r "$prompt" ] || result "fail cannot read or write $prompt"
    grep -q '[^[:space:]]' "$prompt" 2> /dev/null || result "fail empty prompt $prompt"
    for f in "$OUT" "$json" "$log"; do
      if [ -e "$f" ]; then
        [ -f "$f" ] && [ -w "$f" ] || result "fail cannot read or write $f"
      else
        d=$(dirname "$f")
        [ -d "$d" ] && [ -w "$d" ] && [ -x "$d" ] || result "fail cannot read or write $f"
      fi
    done
    out_check "$OUT" "$json" "$log"
  fi

  reviewer_check
  [ "$check" = no ] || result ok

  open_outputs "$OUT" "$json" "$log"
  LOG=$log
  reviewer_run "$prompt" "$RESUME" >&4 2>&5 3>&- 4>&- 5>&-
  EXITED=$?
  reviewer_reply "$json"
}
