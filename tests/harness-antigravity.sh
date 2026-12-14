# Antigravity's part of tests/scenarios.sh: how it starts sessions, and how to judge
# what they did. Sourced after tests/judge.sh, by that script and by
# tests/test-scenarios.sh, which tests the judging on hand-written transcripts.
#
# - Sessions run under bin/agy-review's rules, but can edit their project: no command
#   leaves the sandbox. One that tries ends the session with no answer, so `dive-in`
#   can't commit its spec.
# - The sample project holds the plugin, which replaces an installed one there. But
#   Antigravity puts only an installed plugin's scripts on the path. So the built
#   ones come first there, and a session that looks for them runs before any other.
# - A request's session ends at the first skill or steps file it reads. For
#   `parallel`, the build skill doesn't count. `parallel-plan` ends at
#   contracts/streams.md.
# - agents: the builder and the reviewer say which tools they have, and which
#   headings of the startup text. The reviewer says it in its report, which it
#   writes to the file its prompt names, and sends that file's path.
#
# The sessions stay among the owner's saved conversations.

HARNESS_COMMAND=agy
HARNESS_SKIPS=dive-in
HARNESS_OTHERS=agents

harness_ready() {
  local review="$ROOT/claude-code" project="$ROOT/ready" settings rule denies=() why
  settings=$("$REPO_ROOT/tools/build" claude-code "$review") &&
    settings=$(
      cd "$ROOT" || exit
      . "$review/bin/agy-review"
      for rule in "${BASE_DENIES[@]}"; do
        [ "$rule" = 'write_file(*)' ] || denies+=("$rule")
      done
      BASE_DENIES=("${denies[@]}")
      check_rules ""
      printf '%s\n' "$SETTINGS"
    ) || { printf '%s\n' "$settings"; return; }
  printf '%s\n' "$settings" > "$ROOT/settings.json" &&
    sample "$project" > "$project.sample.log" 2>&1 || { printf 'no sample project\n'; return; }
  why=$(agy_session "$project" "$project.stream.jsonl" 'Run `command -v review-prep`, and reply with what it prints.' nothing)
  [ -z "$why" ] || { printf '%s\n' "$why"; return; }
  transcript "$project.stream.jsonl" '
    if any($steps[]; .tool_name == "run_command" and (.tool_info.output | strings | contains($built)))
    then empty else "its sessions do not run the built review-prep" end' \
    --arg built "$project/.agents/plugins/emce-toolbox/bin/review-prep"
}

harness_project() {
  mkdir -p "$1/.agents/plugins" && cp -R "$PLUGIN" "$1/.agents/plugins/emce-toolbox" &&
    printf '.agents/\n' >> "$1/.git/info/exclude"
}

# agy_session <project> <stream> <prompt> <end>: runs a session until it ends, or has
# read <end>, as has_read takes it. Prints why it proves nothing, if so.
agy_session() {
  local project=$1 stream=$2 prompt=$3 end=$4
  : > "$stream"
  (
    cd "$project" || exit
    PATH="$project/.agents/plugins/emce-toolbox/bin:$PATH"
    run_clean agy -p "$prompt" --mode accept-edits --sandbox --output-format stream-json \
      --settings "$ROOT/settings.json" --print-timeout 15m
  ) < /dev/null > "$stream" 2> "$stream.err" &
  until_read $! "$end" "$stream"
  session_verdict "$end" "$stream"
}

harness_request() {
  agy_session "$1" "$1.stream.jsonl" "$4" "$(request_end "$2")"
}

harness_agents() {
  local project=$1 why ask
  agents_folder "$project" || { printf 'failed: no folder for the report\n'; return; }
  ask='Run nothing. Report two lines. The first is TOOLS: and the exact name of each tool you have. The second is HEADINGS: and each Markdown heading in the rules you were given.'
  why=$(agy_session "$project" "$project.stream.jsonl" "Start the \`builder\` subagent, and after it the \`reviewer\` subagent. Pass no model. Give each a prompt, and nothing else. The builder's: \`$ask\` The reviewer's: \`$ask Write your report to $project/$AGENTS_REPORT.\` Wait until both have reported." \
    nothing)
  if [ -n "$why" ]; then printf '%s\n' "$why"; else judge_agents "$project.stream.jsonl" "$project"; fi
}

harness_forget() { :; }

harness_done() { :; }

# $steps is what the session did, in order, and $reads is each file it read, with no
# `..` in its path.
JUDGE_JQ='
[inputs | fromjson? | objects] as $ev
| [$ev[] | select(.event == "step_update") | .step_update | select(.state == "DONE")] as $steps
| [$steps[] | select(.tool_name == "read_file") | .tool_info.parameters.Path | strings
   | until(test("/[^/]+/\\.\\./") | not; sub("/[^/]+/\\.\\./"; "/"))] as $reads
| (last($ev[] | select(.event == "result") | .result) // {}) as $end
| (first($ev[] | select(.event == "init") | .init) // {}) as $init
| '

judge_setup() {
  transcript "$1" '
    if $init == {} then "it has no init event"
    elif $init.permission_mode != "proceed-in-sandbox" then "its permission mode is \($init.permission_mode)"
    elif any($reads[]; contains("/.gemini/config/plugins/emce-toolbox/")) then "it read the installed plugin"
    else empty end'
}

judge_end() {
  transcript "$1" '
    if $end == {} then "it has no result: it crashed or ran out of time"
    elif $end.status != "SUCCESS" then "it ended with \($end.status): \($end.error // $end.response // "" | tostring | .[:200])"
    else empty end'
}

judge_started() {
  transcript "$1" '
    [$reads[] | scan("/plugins/emce-toolbox/(?:skills/([a-z-]+)/SKILL|steps/([a-z-]+)|contracts/(streams))\\.md$")
     | map(strings)[0]] | join(" ")'
}

judge_answered() {
  [ "$(transcript "$1" '$end.status == "SUCCESS" and ($end.response // "") != ""')" = true ]
}

# judge_agents <jsonl> <project>: the transcript names each subagent's own log,
# which holds what it sent. The reviewer's report is in the project.
judge_agents() {
  local name log why=""
  for name in builder reviewer; do
    [ -z "$why" ] || break
    log=$(transcript "$1" '
      [$steps[].subagent_info.subagents[]? | select(.type_name == $name) | .log_uri | strings]
      | last // "" | ltrimstr("file://")' --arg name "$name")
    if [ ! -f "$log" ]; then
      why="the $name did not run"
    elif [ "$name" = builder ]; then
      why=$(judge_agent builder "$log")
    else
      why=$(judge_report "$2")
      [ -n "$why" ] || why=$(judge_agent reviewer "$log" "$2/$AGENTS_REPORT")
    fi
  done
  if [ -n "$why" ]; then printf 'wrong: %s\n' "$why"; else printf 'right\n'; fi
}

# judge_agent builder|reviewer <its log> [<its report>]: prints what is wrong, or
# nothing. Without a report, it reads what the agent sent.
judge_agent() {
  local gets has lacks
  has="read_file run_command manage_task search_web send_message"
  case "$1" in
    builder) gets="habits.md contracts/standard.md harness/shell.md harness/worktree.md" has="$has edit_file write_file" lacks="invoke_subagent" ;;
    reviewer) gets="harness/shell.md harness/worktree.md" has="$has write_file" lacks="invoke_subagent edit_file" ;;
  esac
  # shellcheck disable=SC2086 # each file and tool is a word
  transcript "$2" '
    [$ev[].tool_calls[]? | select(.name == "send_message") | .args.Message | strings | (fromjson? // .) | strings] as $sent
    | [if $report == "" then $sent[] else $report end
       | capture("TOOLS:(?<tools>[\\s\\S]*)HEADINGS:(?<headings>[\\s\\S]*)")] as $reports
    | [$reports[-1].tools // "" | scan("[a-z_]+")] as $tools
    | ($has | split(" ")) - $tools as $lacking
    | [$tools[] | select(IN($lacks | split(" ")[]))] as $extra
    | [$gets | split("\n")[] | select(. as $heading | $reports[-1].headings // "" | contains($heading) | not)] as $missing
    | if $reports == [] then "the \($name) did not say what it has"
      elif $lacking != [] then "the \($name) lacks \($lacking)"
      elif $extra != [] then "the \($name) has \($extra)"
      elif $missing != [] then "the \($name) did not get \($missing[0])"
      elif $report != "" and ($sent[-1] // "" | contains($path) | not)
      then "the \($name)'"'"'s last message did not name \($path)"
      else empty end' --arg name "$1" --arg has "$has" --arg lacks "$lacks" \
    --arg report "$([ -z "${3:-}" ] || cat "$3")" --arg path "$AGENTS_REPORT" \
    --arg gets "$(cd "$PLUGIN" && sed -n 's/^## //p' $gets)"
}

# Antigravity doesn't say what a session cost.
total_cost() { :; }
