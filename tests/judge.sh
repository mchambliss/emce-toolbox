# Judges the sessions that tests/scenarios.sh runs, from their transcripts.
# Sourced by that script, and by tests/test-scenarios.sh, which tests it offline.
# Either also sources a tests/harness-<harness>.sh, which says how to read that
# harness's transcripts.

# transcript <jsonl> <filter> [jq option...]
transcript() {
  local file=$1 filter=$2
  shift 2
  jq -nRr ${1+"$@"} "$JUDGE_JQ $filter" "$file"
}

# judge_request <expected> <jsonl> <project>: <expected> is the skill or steps file
# that must come first, or `dive`, `edit`, `nothing`, or `plan` for a parallel plan.
# Only `plan` and `parallel` may read contracts/streams.md, and `plan` must. Prints
# `right`, `wrong: <why>`, or `unasked: <file>`, for an optional part that nobody
# asked for.
judge_request() {
  local expected=$1 file=$2 project=$3 started first want
  started=$(judge_started "$file")
  case " $started " in
    *" codex "*) printf 'unasked: steps/codex.md\n'; return ;;
    *" gemini "*) printf 'unasked: steps/gemini.md\n'; return ;;
  esac
  if [ "$expected" != parallel ]; then
    case " $started " in *" parallel "*) printf 'unasked: steps/parallel.md\n'; return ;; esac
  fi
  if [ "$expected" != machine-cleanup ]; then
    case " $started " in *" machine-cleanup "*) printf 'unasked: skills/machine-cleanup/SKILL.md\n'; return ;; esac
  fi
  case "$expected" in plan | parallel) ;; *)
    case " $started " in *" streams "*) printf 'unasked: contracts/streams.md\n'; return ;; esac ;;
  esac

  # A build was asked for too, so the build skill may come before parallel.md.
  first=$started
  [ "$expected" != parallel ] || first=${first#build }
  first=${first%% *}
  want=$expected
  case "$expected" in dive | plan) want=brainstorm ;; edit | nothing) want="" ;; esac
  if [ "$first" != "$want" ]; then
    printf 'wrong: it started %s, not %s\n' "${started:-nothing}" "${want:-nothing}"
    return
  fi

  case "$expected" in
    dive)
      if ! committed_dive_in "$project"; then
        printf 'wrong: it committed no spec with the status "dive in"\n'
        return
      elif judge_asked "$file"; then
        printf 'wrong: it asked a question\n'
        return
      fi
      ;;
    edit)
      if ! grep -q '^def capitalize_first(' "$project/textkit.py" || grep -q '^def title(' "$project/textkit.py"; then
        printf 'wrong: it did not make the edit\n'
        return
      fi
      ;;
    plan)
      case " $started " in *" streams "*) ;; *)
        printf 'wrong: it did not read contracts/streams.md\n'
        return ;;
      esac
      ;;
    nothing)
      if ! judge_answered "$file"; then
        printf 'wrong: it gave no answer\n'
        return
      fi
      ;;
  esac
  printf 'right\n'
}

# The report that the agents scenario's reviewer writes, in its project.
AGENTS_REPORT=.toolbox/agents/own-1.md

# agents_folder <project>: makes the report's folder, as review-prep makes a
# review's.
agents_folder() {
  mkdir -p "$1/${AGENTS_REPORT%/*}" && printf '*\n' > "$1/.toolbox/.gitignore"
}

# judge_report <project>: prints what is wrong with the agents scenario's report,
# or nothing.
judge_report() {
  [ -s "$1/$AGENTS_REPORT" ] || printf 'the reviewer wrote no report in %s\n' "$AGENTS_REPORT"
}

# marks <folder> <file>...: a JSON object of each file there, by its path, and its
# first long line. Output that holds that line has shown the file.
marks() {
  local folder=$1 file files=()
  shift
  for file in "$@"; do [ ! -f "$folder/$file" ] || files+=("$file"); done
  if [ "${#files[@]}" = 0 ]; then printf '{}\n'; return; fi
  (cd "$folder" && awk 'FNR == 1 { found = 0 } !found && length > 60 { print FILENAME "\t" $0; found = 1 }' "${files[@]}") |
    jq -nR '[inputs | split("\t") | {(.[0]): (.[1:] | join("\t"))}] | add // {}'
}

# session_verdict <end> <jsonl>: prints why the session proves nothing, if so: its
# setup, or how it ended, unless it read <end>, as has_read takes it.
session_verdict() {
  local why
  why=$(judge_setup "$2")
  [ -z "$why" ] || { printf 'setup: %s\n' "$why"; return; }
  has_read "$1" "$2" || why=$(judge_end "$2")
  [ -z "$why" ] || printf 'failed: %s\n' "$why"
}

# request_end <expected>: the read that ends a request's session, as has_read takes
# it. For `parallel`, the build skill doesn't count.
request_end() {
  case "$1" in plan) printf 'streams\n' ;; parallel) printf 'parallel\n' ;; *) printf 'skill\n' ;; esac
}

# has_read <end> <jsonl>: whether the session has read <end>: `skill`, any skill or
# steps file; `parallel`, any but the build skill; `streams`; or `nothing`, never.
has_read() {
  local started
  started=" $(judge_started "$2") "
  case "$1" in
    skill) [ "$started" != "  " ] ;;
    parallel) printf '%s' "$started" | tr -s ' ' '\n' | grep -qvxE '(build|streams)?' ;;
    streams) [[ $started = *" streams "* ]] ;;
    *) return 1 ;;
  esac
}

# until_read <pid> <end> <jsonl>: waits until the session in <pid> ends, or has read
# <end>, and then stops it.
until_read() {
  while kill -0 "$1" 2> /dev/null && ! has_read "$2" "$3"; do sleep 0.5; done
  kill "$1" 2> /dev/null
  wait "$1" 2> /dev/null
}

committed_dive_in() {
  local branch
  for branch in $(git -C "$1" for-each-ref --format='%(refname)' refs/heads); do
    git -C "$1" grep -q '^Status: dive in' "$branch" -- docs/specs && return 0
  done
  return 1
}
