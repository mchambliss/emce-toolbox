#!/bin/bash
# Makes the Lookout project in a new folder, then starts an isolated Claude Code
# session in it with the trial's request already sent. Run by hand.
#
# Usage: setup.sh [--check] [<folder>]
#   <folder>  where to make the project. Default: a new folder under $TMPDIR
#   --check   run one cheap turn on Sonnet instead, and print what it loaded

set -eu

KIT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
REPO=$(cd "$KIT/../../.." && pwd -P)

check=""
if [ "${1:-}" = "--check" ]; then
  check=1
  shift
fi

for tool in claude git jq; do
  command -v "$tool" > /dev/null || { printf '%s is missing\n' "$tool" >&2; exit 2; }
done

parent=${1:-$(mktemp -d "${TMPDIR:-/tmp}/ws.XXXXXX")}
mkdir -p "$parent"
parent=$(cd "$parent" && pwd -P)
project="$parent/lookout"
[ ! -e "$project" ] || { printf '%s already exists\n' "$project" >&2; exit 2; }

cp -R "$KIT/seed" "$project"
find "$project" -name __pycache__ -prune -exec rm -rf {} +
git -C "$project" init -q -b main
git -C "$project" config user.name "Lookout Dev"
git -C "$project" config user.email "dev@example.invalid"
git -C "$project" config commit.gpgsign false
git -C "$project" config core.hooksPath /dev/null
git -C "$project" add -A
git -C "$project" commit -q -m "Monitor services, alert on changes, serve a status page"

jq -n --arg home "$HOME" '{
  autoMemoryEnabled: false,
  claudeMdExcludes: ["\($home)/.claude/CLAUDE.md", "\($home)/.claude/rules/**"],
  permissions: {allow: [
    "Read", "Skill", "WebSearch", "WebFetch",
    "Bash(git status:*)", "Bash(git log:*)", "Bash(git diff:*)", "Bash(git show:*)",
    "Bash(git add:*)", "Bash(git commit:*)", "Bash(python3 -m unittest:*)",
    "Bash(review-check:*)", "Bash(review-prep:*)", "Bash(agy-review:*)"
  ]}
}' > "$parent/settings.json"

# A shell inside Claude Code has its own plugins' scripts on the path.
path=$(printf '%s' "$PATH" | tr ':' '\n' | grep -v '/\.claude/plugins/' | paste -s -d : -)
envs=("HOME=$HOME" "PATH=$path" "TERM=${TERM:-xterm-256color}")
for var in USER LANG TMPDIR SHELL COLORTERM; do
  [ -z "${!var+set}" ] || envs+=("$var=${!var}")
done
flags=(--plugin-dir "$REPO" --setting-sources project --settings "$parent/settings.json" --strict-mcp-config)

cd "$project"
if [ -n "$check" ]; then
  env -i "${envs[@]}" claude -p "Reply with the single word: ready" "${flags[@]}" \
    --model sonnet --max-turns 1 --no-session-persistence --output-format stream-json --verbose < /dev/null |
    jq -rs --arg rules "$(head -n 1 "$REPO/rules.md")" '
      (map(select(.type == "system" and .subtype == "init")) | first // {}) as $init
      | (map(select(.subtype == "hook_response" and .hook_event == "SessionStart") | .output // "")) as $start
      | [$init.plugins[]? | select(.source | endswith("@builtin") | not) | "\(.name) \(.path)"] as $plugins
      | [$init.skills[]?, $init.agents[]? | select(contains(":") and (startswith("emce-toolbox:") | not))] as $others
      | "plugins: \($plugins | join(", "))",
        "from other plugins: \(if $others == [] then "none" else $others | join(", ") end)",
        "MCP servers: \($init.mcp_servers | length)",
        "memory: \(if $init.memory_paths == null then "off" else "on" end)",
        "startup rules: \(if any($start[]; startswith($rules)) then "loaded" else "missing" end)"'
  exit
fi

printf 'Project: %s\n' "$project"
exec env -i "${envs[@]}" claude "${flags[@]}" --model opus --permission-mode acceptEdits \
  --name lookout "$(cat "$KIT/request.txt")"
