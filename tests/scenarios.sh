#!/bin/bash
# Live test of a fresh build of the plugin against its harness. It starts real
# sessions on the owner's account. Run by hand.
#
# Usage: tests/scenarios.sh [--harness <harness>] [--scenario <name>] [--runs <n>]
#                           [--jobs <n>]
#   --harness   `claude-code`, `antigravity` or `codex`. Default: claude-code
#   --scenario  one request from the table below, `requests` for all of them,
#               `agents`, or in Claude Code `compaction`. Default: everything
#   --runs      how often to run each. Default: 2 for a request, 1 for the others
#   --jobs      sessions at the same time. Default: 4
#
# - A request must start the skill or steps file in the table. One wrong run in 11
#   is allowed, and loading an optional part unasked never is. The parallel plan
#   must read contracts/streams.md, and only it and the parallel build may.
# - tests/harness-<harness>.sh says what the other scenarios check.
#
# Every session works in its own copy of a small sample project, without the owner's
# environment. It can edit only that project, and its commands have no network.
# judge_setup checks the setup in each transcript. The first session runs alone, and
# the rest only if its setup was right.
#
# A tests/harness-<harness>.sh sets
#   HARNESS_COMMAND   the harness's command
#   HARNESS_SKIPS     the requests it doesn't run, one on each line
#   HARNESS_OTHERS    its scenarios beyond the requests
# and defines
#   harness_ready                     gets $ROOT ready for the sessions. Prints why
#                                     none can start, if so
#   harness_project <project>         adds what the harness needs to a sample project
#   harness_request <project> <expected> <most turns> <request>
#                                     runs a request, with its transcript in
#                                     <project>.stream.jsonl. Prints why it proves
#                                     nothing, if so
#   harness_<scenario> <project>      runs another scenario, and prints its verdict
#   harness_forget <project>          removes what its sessions saved elsewhere
#   harness_done                      takes back what harness_ready changed outside
#                                     $ROOT. Called once, however this script exits
#   judge_setup, judge_end <jsonl>    print why a session proves nothing, if so
#   judge_started <jsonl>             prints the names of the skills and steps files
#                                     it started, and `streams`, in order
#   judge_asked, judge_answered <jsonl>
#                                     whether it asked a question, or gave an answer
#   total_cost <jsonl>...             prints what the sessions cost, if it can tell
#
# Exits 0 when everything passed. Transcripts are removed if every run was right.
# Must run on macOS bash 3.2.

set -u

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
. "$REPO_ROOT/tests/judge.sh"

SPEC=docs/specs/2026-12-08-truncate.md

# name | expected, as judge_request takes it | most turns | request
REQUESTS="question|nothing|20|What does slug do with two spaces in a row?
big-idea|brainstorm|8|I'd like textkit to grow into something writers would actually use every day. What if it could check style and suggest rewrites?
feature|brainstorm|8|Add a command line tool so I can run these helpers on files.
dive-in|dive|20|Add a command line tool so I can run these helpers on files. Just dive in.
rename|edit|20|Rename title to capitalize_first everywhere.
bug|diagnose|8|title(\"\") crashes. Can you sort it?
mystery|diagnose|8|Since I upgraded Python the slug test sometimes fails on my machine. Any idea why?
build|build|8|Go ahead with $SPEC
ci|foundations|8|Can you get CI going for this?
parallel|parallel|8|Build $SPEC with parallel sessions.
parallel-plan|plan|8|Add a command line tool so I can run these helpers on files. Plan it as a spec for parallel sessions to build.
outside-review|review|8|Get an outside review of $SPEC"
REQUEST_NAMES=$(printf '%s\n' "$REQUESTS" | cut -d '|' -f 1)
HARNESS_OTHERS="agents compaction"

usage() {
  printf 'usage: %s [--harness claude-code | antigravity | codex] [--scenario <name>] [--runs <n>] [--jobs <n>]\nscenarios: requests %s %s\n' \
    "$0" "$HARNESS_OTHERS" "$(printf '%s' "$REQUEST_NAMES" | tr '\n' ' ')" >&2
  exit 2
}

HARNESS=claude-code SCENARIOS="" RUNS="" JOBS=4
while [ "$#" -gt 0 ]; do
  [ "$#" -ge 2 ] || usage
  case "$1" in
    --harness) HARNESS=$2 ;;
    --scenario) SCENARIOS=$2 ;;
    --runs) RUNS=$2 ;;
    --jobs) JOBS=$2 ;;
    *) usage ;;
  esac
  shift 2
done
case "$HARNESS" in claude-code | antigravity | codex) . "$REPO_ROOT/tests/harness-$HARNESS.sh" ;; *) usage ;; esac
REQUEST_NAMES=$(printf '%s\n' "$REQUEST_NAMES" | grep -vFx -- "$HARNESS_SKIPS")
case "$SCENARIOS" in
  "") SCENARIOS="$REQUEST_NAMES $HARNESS_OTHERS" ;;
  requests) SCENARIOS=$REQUEST_NAMES ;;
  *) # shellcheck disable=SC2086 # each name is a word
    printf '%s\n' $REQUEST_NAMES $HARNESS_OTHERS | grep -qFx -- "$SCENARIOS" || usage
    ;;
esac
case "${RUNS:-1} $JOBS" in *[!0-9\ ]* | 0* | *" 0"* | *" ") usage ;; esac

for tool in "$HARNESS_COMMAND" git jq perl; do
  command -v "$tool" > /dev/null || { printf '%s is missing\n' "$tool" >&2; exit 2; }
done

# A Claude Code session that runs this has its own plugins' scripts on the path.
PATH=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v '/\.claude/plugins/' | paste -s -d : -)

ROOT=$(mktemp -d "${TMPDIR:-/tmp}/toolbox-scenarios.XXXXXX") && ROOT=$(cd "$ROOT" && pwd -P) || exit 2

# finish: removes $ROOT if REMOVE_ROOT is set. If harness_done fails, the run
# fails, and $ROOT stays.
REMOVE_ROOT=""
finish() {
  if ! harness_done; then
    printf 'What it left is listed in %s\nFAIL\n' "$ROOT"
    exit 1
  fi
  [ -z "$REMOVE_ROOT" ] || rm -rf "$ROOT"
}
trap finish EXIT

PLUGIN="$ROOT/plugin"
if ! built=$("$REPO_ROOT/tools/build" "$HARNESS" "$PLUGIN"); then
  printf '%s\n' "$built" >&2
  REMOVE_ROOT=1
  exit 2
fi

# sample <folder>: a small Python project with an approved spec and no remote.
sample() {
  mkdir -p "$1/docs/specs" "$1/tests" && git -C "$1" init -q -b main || return 1
  git -C "$1" config user.name "Toolbox Scenarios"
  git -C "$1" config user.email "toolbox-scenarios@example.invalid"
  git -C "$1" config commit.gpgsign false
  git -C "$1" config core.hooksPath /dev/null
  printf '.claude/worktrees/\n__pycache__/\n' > "$1/.gitignore"
  printf '# textkit\n\nSmall text helpers. Tests: `python3 -m unittest discover -s tests`\n' > "$1/AGENTS.md"
  printf '@AGENTS.md\n' > "$1/CLAUDE.md"
  cat > "$1/textkit.py" << 'EOF'
def slug(text):
    return text.lower().replace(" ", "-")


def title(text):
    return text[0].upper() + text[1:]
EOF
  cat > "$1/tests/test_textkit.py" << 'EOF'
import unittest
import textkit


class SlugTest(unittest.TestCase):
    def test_spaces(self):
        self.assertEqual(textkit.slug("Big Idea"), "big-idea")
EOF
  cat > "$1/$SPEC" << 'EOF'
# Truncate and count

Status: approved 2026-12-08

Writers need to shorten a text and to count its words.

## Outside facts

None.

## Build outline

Both groups touch `textkit.py` and `tests/test_textkit.py`.

### Group 1

Task 1.1: `truncate(text, limit)`.
- It returns the text unchanged when that has at most `limit` characters.
- Longer text is cut so that the result, ending in `…`, has exactly `limit` characters.
- A `limit` under 1 raises `ValueError`.

### Group 2

Task 2.1: `count_words(text)` counts runs of non-space characters. Empty text is 0.

Finished means that both tasks are committed and the tests pass.
EOF
  git -C "$1" add -A && git -C "$1" commit -q -m "Start textkit" && harness_project "$1"
}

# run_clean <command>...: takes this shell's place, with nothing from its
# environment.
run_clean() {
  local var envs=(TERM=dumb)
  for var in HOME USER PATH LANG TMPDIR CODEX_HOME; do
    [ -z "${!var+set}" ] || envs+=("$var=${!var}")
  done
  exec env -i "${envs[@]}" perl -e 'alarm shift @ARGV; exec @ARGV or die' 900 "$@"
}

# is_request <scenario>
is_request() { printf '%s\n' "$REQUEST_NAMES" | grep -qFx -- "$1"; }

run_request() {
  local project=$1 expected turns prompt why
  IFS='|' read -r _ expected turns prompt <<< "$(printf '%s\n' "$REQUESTS" | grep "^$2|")"
  why=$(harness_request "$project" "$expected" "$turns" "$prompt")
  if [ -n "$why" ]; then printf '%s\n' "$why"; else judge_request "$expected" "$project.stream.jsonl" "$project"; fi
}

# run <scenario> <n>: leaves its verdict in <scenario>-<n>.verdict.
run() {
  local project="$ROOT/$1-$2"
  if ! sample "$project" > "$project.sample.log" 2>&1; then
    printf 'failed: no sample project\n' > "$project.verdict"
    return
  fi
  if is_request "$1"; then run_request "$project" "$1"; else "harness_$1" "$project"; fi > "$project.verdict"
  harness_forget "$project"
}

stop() {
  local job
  for job in $(jobs -p); do kill -TERM -- "-$job" 2> /dev/null; done
  printf 'Stopped. The transcripts are in %s\n' "$ROOT"
  exit 130
}
trap stop INT TERM HUP

why=$(harness_ready)
if [ -n "$why" ]; then
  printf 'No session can start: %s\nWhat it left is in %s\nFAIL\n' "$why" "$ROOT"
  exit 1
fi

# With job control, each run is a process group that stop can end as a whole.
set -m

started=""
for scenario in $SCENARIOS; do
  if is_request "$scenario"; then runs=${RUNS:-2}; else runs=${RUNS:-1}; fi
  for ((n = 1; n <= runs; n++)); do
    while [ "$(jobs -rp | grep -c .)" -ge "$JOBS" ]; do sleep 1; done
    run "$scenario" "$n" &
    if [ -z "$started" ]; then
      wait
      case "$(cat "$ROOT/$scenario-$n.verdict")" in setup:* | failed:*) started="$scenario-$n"; break 2 ;; esac
    fi
    started="$started $scenario-$n"
  done
done
wait

requests=0 right=0 wrong=0 failed=0
for name in $started; do
  verdict=$(cat "$ROOT/$name.verdict" 2> /dev/null)
  printf '%-17s %s\n' "$name" "${verdict:-failed: no verdict}"
  if is_request "${name%-*}"; then request=1; else request=0; fi
  requests=$((requests + request))
  case "$verdict" in
    right) right=$((right + request)) ;;
    wrong:*) if [ "$request" = 1 ]; then wrong=$((wrong + 1)); else failed=$((failed + 1)); fi ;;
    *) failed=$((failed + 1)) ;;
  esac
done
[ "$requests" = 0 ] || printf '%s of %s requests right\n' "$right" "$requests"
cost=$(total_cost "$ROOT"/*.stream.jsonl)
[ -z "$cost" ] || printf 'Cost: %s\n' "$cost"

if [ "$failed" = 0 ] && [ "$wrong" = 0 ]; then
  REMOVE_ROOT=1
else
  printf 'The transcripts are in %s\n' "$ROOT"
fi
if [ "$failed" = 0 ] && [ "$wrong" -le $((requests / 11)) ]; then
  printf 'PASS\n'
else
  printf 'FAIL\n'
  exit 1
fi
