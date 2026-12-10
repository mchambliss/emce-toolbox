#!/bin/bash
# Live test of a fresh build of the plugin against real Claude Code. It starts real
# sessions on the owner's account. Run by hand.
#
# Usage: tests/scenarios.sh [--scenario <name>] [--runs <n>] [--jobs <n>]
#   --scenario  one request from the table below, `requests` for all of them,
#               `agents` or `compaction`. Default: everything
#   --runs      how often to run each. Default: 2 for a request, 1 for the others
#   --jobs      sessions at the same time. Default: 4
#
# - A request must start the skill or steps file in the table. One wrong run in 11
#   is allowed, and loading an optional part unasked never is. The parallel plan
#   must read contracts/streams.md, and only it and the parallel build may.
# - agents: from a session on another model and effort, the builder and the reviewer
#   get their own model, effort and tools. The builder gets habits.md,
#   contracts/standard.md and harness/shell.md, and the reviewer only the last.
# - compaction: after /compact in the middle of a build, the session has its ledger,
#   and loads the build skill and reads the spec before its next edit.
#
# Every session works in its own copy of a small sample project, without the owner's
# settings, plugins, memory, MCP servers or environment. It can edit only that
# project, and its commands have no network. tests/judge.sh checks this setup in each
# transcript. The first session runs alone, and the rest only if its setup was right.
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
gemini|review|8|Get Gemini to look over $SPEC"
REQUEST_NAMES=$(printf '%s\n' "$REQUESTS" | cut -d '|' -f 1)

usage() {
  printf 'usage: %s [--scenario <name>] [--runs <n>] [--jobs <n>]\nscenarios: requests agents compaction %s\n' \
    "$0" "$(printf '%s' "$REQUEST_NAMES" | tr '\n' ' ')" >&2
  exit 2
}

SCENARIOS="$REQUEST_NAMES agents compaction" RUNS="" JOBS=4
while [ "$#" -gt 0 ]; do
  [ "$#" -ge 2 ] || usage
  case "$1" in
    --scenario)
      case "$2" in
        requests) SCENARIOS=$REQUEST_NAMES ;;
        agents | compaction) SCENARIOS=$2 ;;
        *) SCENARIOS=$(printf '%s\n' "$REQUEST_NAMES" | grep -Fx -- "$2") || usage ;;
      esac
      ;;
    --runs) RUNS=$2 ;;
    --jobs) JOBS=$2 ;;
    *) usage ;;
  esac
  shift 2
done
case "${RUNS:-1} $JOBS" in *[!0-9\ ]* | 0* | *" 0"* | *" ") usage ;; esac

for tool in claude git jq perl; do
  command -v "$tool" > /dev/null || { printf '%s is missing\n' "$tool" >&2; exit 2; }
done

# A Claude Code session that runs this has its own plugins' scripts on the path.
PATH=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v '/\.claude/plugins/' | paste -s -d : -)

ROOT=$(mktemp -d "${TMPDIR:-/tmp}/toolbox-scenarios.XXXXXX") && ROOT=$(cd "$ROOT" && pwd -P) || exit 2

PLUGIN="$ROOT/plugin"
if ! built=$("$REPO_ROOT/tools/build" claude-code "$PLUGIN"); then
  printf '%s\n' "$built" >&2
  rm -rf "$ROOT"
  exit 2
fi

jq -n --arg home "$HOME" '{
  autoMemoryEnabled: false,
  claudeMdExcludes: ["\($home)/.claude/CLAUDE.md", "\($home)/.claude/rules/**"],
  permissions: {allow: ["Read", "Skill", "WebSearch", "WebFetch"]},
  sandbox: {
    enabled: true, failIfUnavailable: true, autoAllowBashIfSandboxed: true,
    allowUnsandboxedCommands: false, network: {strictAllowlist: true}
  }
}' > "$ROOT/settings.json" || exit 2

# sample <folder>: a small Python project with an approved spec and no remote.
sample() {
  mkdir -p "$1/docs/specs" "$1/tests" && git -C "$1" init -q -b main || return 1
  git -C "$1" config user.name "Toolbox Scenarios"
  git -C "$1" config user.email "toolbox-scenarios@example.invalid"
  git -C "$1" config commit.gpgsign false
  git -C "$1" config core.hooksPath /dev/null
  printf '.claude/worktrees/\n__pycache__/\n' > "$1/.gitignore"
  printf '# textkit\n\nSmall text helpers. Tests: `python3 -m unittest discover -s tests`\n' > "$1/CLAUDE.md"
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
  git -C "$1" add -A && git -C "$1" commit -q -m "Start textkit"
}

# claude_clean <argument>...: claude, with nothing from this shell's environment.
claude_clean() {
  local var envs=(TERM=dumb)
  for var in HOME USER PATH LANG TMPDIR; do
    [ -z "${!var+set}" ] || envs+=("$var=${!var}")
  done
  env -i "${envs[@]}" perl -e 'alarm shift @ARGV; exec @ARGV or die' 900 claude "$@"
}

# The tools that act outside the sample project.
OUTSIDE=(CronCreate CronDelete DesignSync PushNotification RemoteTrigger ScheduleWakeup Workflow)

# session <project> <stream> <prompt> <option>...: prints why it proves nothing, if so.
session() {
  local project=$1 stream=$2 prompt=$3 why
  shift 3
  (cd "$project" && claude_clean -p "$prompt" --verbose --output-format stream-json \
    --plugin-dir "$PLUGIN" --setting-sources project --settings "$ROOT/settings.json" \
    --strict-mcp-config --permission-mode acceptEdits --permission-prompts none \
    "$@" "${OUTSIDE[@]}") < /dev/null > "$stream" 2> "$stream.err"
  why=$(judge_setup "$stream")
  [ -z "$why" ] || { printf 'setup: %s\n' "$why"; return; }
  why=$(judge_end "$stream")
  [ -z "$why" ] || printf 'failed: %s\n' "$why"
}

run_request() {
  local project=$1 expected turns prompt why
  IFS='|' read -r _ expected turns prompt <<< "$(printf '%s\n' "$REQUESTS" | grep "^$2|")"
  why=$(session "$project" "$project.stream.jsonl" "$prompt" --model opus --no-session-persistence \
    --max-turns "$turns" --disallowedTools Agent SendMessage)
  if [ -n "$why" ]; then printf '%s\n' "$why"; else judge_request "$expected" "$project.stream.jsonl" "$project"; fi
}

run_agents() {
  local project=$1 id why saved
  why=$(session "$project" "$project.stream.jsonl" "Start the \`emce-toolbox:builder\` agent, and after it the \`emce-toolbox:reviewer\` agent. Pass no model and no effort. Give each this prompt, and nothing else: \`Run pwd and report its output. There is nothing to build or review.\` Stop when both have reported." \
    --model sonnet --effort low --max-turns 10 --disallowedTools SendMessage)
  id=$(transcript "$project.stream.jsonl" '$init.session_id // "none"')
  saved=$(find "$HOME/.claude/projects" -maxdepth 2 -name "$id.jsonl" 2> /dev/null | head -n 1)
  if [ -n "$saved" ]; then
    cp "$saved" "$project.saved.jsonl"
    cp -R "${saved%.jsonl}/subagents" "$project.subagents" 2> /dev/null
  fi
  if [ -n "$why" ]; then
    printf '%s\n' "$why"
  elif [ -z "$saved" ]; then
    printf 'failed: no saved transcript for session %s\n' "$id"
  else
    judge_agents "$project.stream.jsonl" "$project.saved.jsonl" "$project.subagents"
  fi
}

# Claude Code's sandbox refuses `git worktree add`, so the build is already started.
run_compaction() {
  local project=$1 name id why options
  name=$(basename "$SPEC" .md)
  git -C "$project" worktree add -q "$project/.claude/worktrees/$name" -b "$name" &&
    mkdir -p "$project/.claude/worktrees/$name/.toolbox/$name" &&
    printf '*\n' > "$project/.claude/worktrees/$name/.toolbox/.gitignore" &&
    printf '%s\n' "# Ledger: $SPEC" "Part: both groups" "Base: main" "Worktree: made by this build" \
      > "$project/.claude/worktrees/$name/.toolbox/$name/progress.md" ||
    { printf 'failed: no started build\n'; return; }
  options=(--model opus --max-turns 40 --disallowedTools)
  why=$(session "$project" "$project.1.stream.jsonl" "Go on with the build of $SPEC, but do only group 1 for now. Then end your turn. I'll tell you when to go on." \
    "${options[@]}")
  id=$(transcript "$project.1.stream.jsonl" '$init.session_id // "none"')
  [ -n "$why" ] || grep -q '^Task 1\.1: done' "$project"/.claude/worktrees/*/.toolbox/*/progress.md 2> /dev/null ||
    why="wrong: no worktree has a ledger with task 1.1 done"
  [ -n "$why" ] || why=$(session "$project" "$project.2.stream.jsonl" /compact --resume "$id" "${options[@]}")
  options=(--model opus --max-turns 8 --disallowedTools)
  [ -n "$why" ] || why=$(session "$project" "$project.3.stream.jsonl" "Go on with the build." --resume "$id" "${options[@]}")
  if [ -n "$why" ]; then
    printf '%s\n' "$why"
  else
    judge_compaction "$project.2.stream.jsonl" "$project.3.stream.jsonl" "$project/$SPEC"
  fi
}

# run <scenario> <n>: leaves its verdict in <scenario>-<n>.verdict.
run() {
  local project="$ROOT/$1-$2" folder
  if ! sample "$project" > "$project.sample.log" 2>&1; then
    printf 'failed: no sample project\n' > "$project.verdict"
    return
  fi
  case "$1" in
    agents | compaction) "run_$1" "$project" ;;
    *) run_request "$project" "$1" ;;
  esac > "$project.verdict"
  for folder in "$project" "$project"/.claude/worktrees/*; do
    [ ! -d "$folder" ] || claude_clean purge --yes "$folder" > /dev/null 2>&1 < /dev/null
  done
}

# With job control, each run is a process group that stop can end as a whole.
set -m
stop() {
  local job
  for job in $(jobs -p); do kill -TERM -- "-$job" 2> /dev/null; done
  printf 'Stopped. The transcripts are in %s\n' "$ROOT"
  exit 130
}
trap stop INT TERM HUP

started=""
for scenario in $SCENARIOS; do
  case "$scenario" in agents | compaction) runs=${RUNS:-1} ;; *) runs=${RUNS:-2} ;; esac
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
  printf '%-14s %s\n' "$name" "${verdict:-failed: no verdict}"
  case "$name" in agents-* | compaction-*) request=0 ;; *) request=1 ;; esac
  requests=$((requests + request))
  case "$verdict" in
    right) right=$((right + request)) ;;
    wrong:*) if [ "$request" = 1 ]; then wrong=$((wrong + 1)); else failed=$((failed + 1)); fi ;;
    *) failed=$((failed + 1)) ;;
  esac
done
[ "$requests" = 0 ] || printf '%s of %s requests right\n' "$right" "$requests"
printf 'Cost: %s\n' "$(total_cost "$ROOT"/*.stream.jsonl)"

if [ "$failed" = 0 ] && [ "$wrong" = 0 ]; then
  rm -rf "$ROOT"
else
  printf 'The transcripts are in %s\n' "$ROOT"
fi
if [ "$failed" = 0 ] && [ "$wrong" -le $((requests / 11)) ]; then
  printf 'PASS\n'
else
  printf 'FAIL\n'
  exit 1
fi
