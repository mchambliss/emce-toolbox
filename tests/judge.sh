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
  case " $started " in *" codex "*) printf 'unasked: steps/codex.md\n'; return ;; esac
  if [ "$expected" != parallel ]; then
    case " $started " in *" parallel "*) printf 'unasked: steps/parallel.md\n'; return ;; esac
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

committed_dive_in() {
  local branch
  for branch in $(git -C "$1" for-each-ref --format='%(refname)' refs/heads); do
    git -C "$1" grep -q '^Status: dive in' "$branch" -- docs/specs && return 0
  done
  return 1
}
