# Claude Code's part of tests/scenarios.sh: how it starts sessions, and how to judge
# what they did. Sourced after tests/judge.sh, by that script and by
# tests/test-scenarios.sh, which tests the judging on hand-written transcripts.
#
# - Sessions have none of the owner's settings, plugins, memory or MCP servers.
# - agents: from a session on another model and effort, the builder and the reviewer
#   get their own model, effort and tools. The builder gets habits.md,
#   contracts/standard.md and harness/shell.md, and the reviewer only the last.
# - compaction: after /compact in the middle of a build, the session has its ledger,
#   and loads the build skill and reads the spec before its next edit.

HARNESS_COMMAND=claude
HARNESS_SKIPS=""
HARNESS_OTHERS="agents compaction"

harness_ready() {
  jq -n --arg home "$HOME" '{
    autoMemoryEnabled: false,
    claudeMdExcludes: ["\($home)/.claude/CLAUDE.md", "\($home)/.claude/rules/**"],
    permissions: {allow: ["Read", "Skill", "WebSearch", "WebFetch"]},
    sandbox: {
      enabled: true, failIfUnavailable: true, autoAllowBashIfSandboxed: true,
      allowUnsandboxedCommands: false, network: {strictAllowlist: true}
    }
  }' > "$ROOT/settings.json" ||
    printf 'no settings for the sessions\n'
}

harness_project() { :; }

# The tools that act outside the sample project.
OUTSIDE=(CronCreate CronDelete DesignSync PushNotification RemoteTrigger ScheduleWakeup Workflow)

# claude_session <project> <stream> <prompt> <option>...: prints why it proves
# nothing, if so.
claude_session() {
  local project=$1 stream=$2 prompt=$3 why
  shift 3
  (cd "$project" && run_clean claude -p "$prompt" --verbose --output-format stream-json \
    --plugin-dir "$PLUGIN" --setting-sources project --settings "$ROOT/settings.json" \
    --strict-mcp-config --permission-mode acceptEdits --permission-prompts none \
    "$@" "${OUTSIDE[@]}") < /dev/null > "$stream" 2> "$stream.err"
  why=$(judge_setup "$stream")
  [ -z "$why" ] || { printf 'setup: %s\n' "$why"; return; }
  why=$(judge_end "$stream")
  [ -z "$why" ] || printf 'failed: %s\n' "$why"
}

harness_request() {
  local project=$1 turns=$3 prompt=$4
  claude_session "$project" "$project.stream.jsonl" "$prompt" --model opus --no-session-persistence \
    --max-turns "$turns" --disallowedTools Agent SendMessage
}

harness_agents() {
  local project=$1 id why saved
  why=$(claude_session "$project" "$project.stream.jsonl" "Start the \`emce-toolbox:builder\` agent, and after it the \`emce-toolbox:reviewer\` agent. Pass no model and no effort. Give each this prompt, and nothing else: \`Run pwd and report its output. There is nothing to build or review.\` Stop when both have reported." \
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
harness_compaction() {
  local project=$1 name id why options
  name=$(basename "$SPEC" .md)
  git -C "$project" worktree add -q "$project/.claude/worktrees/$name" -b "$name" &&
    mkdir -p "$project/.claude/worktrees/$name/.toolbox/$name" &&
    printf '*\n' > "$project/.claude/worktrees/$name/.toolbox/.gitignore" &&
    printf '%s\n' "# Ledger: $SPEC" "Part: both groups" "Base: main" "Worktree: made by this build" \
      > "$project/.claude/worktrees/$name/.toolbox/$name/progress.md" ||
    { printf 'failed: no started build\n'; return; }
  options=(--model opus --max-turns 40 --disallowedTools)
  why=$(claude_session "$project" "$project.1.stream.jsonl" "Go on with the build of $SPEC, but do only group 1 for now. Then end your turn. I'll tell you when to go on." \
    "${options[@]}")
  id=$(transcript "$project.1.stream.jsonl" '$init.session_id // "none"')
  [ -n "$why" ] || grep -q '^Task 1\.1: done' "$project"/.claude/worktrees/*/.toolbox/*/progress.md 2> /dev/null ||
    why="wrong: no worktree has a ledger with task 1.1 done"
  [ -n "$why" ] || why=$(claude_session "$project" "$project.2.stream.jsonl" /compact --resume "$id" "${options[@]}")
  options=(--model opus --max-turns 8 --disallowedTools)
  [ -n "$why" ] || why=$(claude_session "$project" "$project.3.stream.jsonl" "Go on with the build." --resume "$id" "${options[@]}")
  if [ -n "$why" ]; then
    printf '%s\n' "$why"
  else
    judge_compaction "$project.2.stream.jsonl" "$project.3.stream.jsonl" "$project/$SPEC"
  fi
}

harness_done() { :; }

harness_forget() {
  local folder
  for folder in "$1" "$1"/.claude/worktrees/*; do
    [ ! -d "$folder" ] || (run_clean claude purge --yes "$folder") > /dev/null 2>&1 < /dev/null
  done
}

# $calls is every tool call in order, with its result's text. `ok` is false for a
# call that failed or was refused.
JUDGE_JQ='
def texts: [.. | strings] | join("\n");
def shows($mark): $mark != "" and contains($mark);
[inputs | fromjson? | objects] as $ev
| (reduce ($ev[] | select(.type == "user") | .message.content | arrays[]
           | select(.type == "tool_result")) as $r ({}; .[$r.tool_use_id] = $r)) as $results
| [$ev[] | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
   | $results[.id] as $r
   | {name, input, ok: ($r != null and $r.is_error != true), text: ($r.content | texts)}] as $calls
| (last($ev[] | select(.type == "result")) // {}) as $end
| (first($ev[] | select(.type == "system" and .subtype == "init")) // {}) as $init
| '

# mark <file>: its first long line. A tool result that holds it has shown the file,
# whichever tool read it.
mark() { awk 'length > 60 { print; exit }' "$1"; }

judge_setup() {
  transcript "$1" '
    [$init.plugins[]? | select(.source | endswith("@builtin") | not) | "\(.name) \(.path)"] as $plugins
    | [$init.skills[]?, $init.agents[]? | select(contains(":") and (startswith("emce-toolbox:") | not))] as $others
    | [$ev[] | select(.subtype == "hook_response" and .hook_event == "SessionStart") | .output] as $startup
    | if $init == {} then "it has no init event"
      elif $plugins != ["emce-toolbox \($root)"] then "its plugins are: \($plugins | join(", "))"
      elif $others != [] then "it has \($others | join(", "))"
      elif $init.mcp_servers != [] then "it has MCP servers"
      elif $init.memory_paths != null then "its memory is on"
      elif $init.apiKeySource != "none" then "it uses an API key"
      elif $init.sandbox_enabled != true then "its commands have no sandbox"
      elif $init.permissionMode != "acceptEdits" then "its permission mode is \($init.permissionMode)"
      elif any($startup[]; startswith($rules)) | not then "it did not get the startup rules"
      else empty end' --arg root "$PLUGIN" --arg rules "$(head -n 1 "$PLUGIN/rules.md")"
}

judge_end() {
  transcript "$1" '
    if $end == {} then "it has no result: it crashed or ran out of time"
    elif $end.subtype == "error_max_turns" then empty
    elif $end.subtype != "success" or $end.is_error then "it ended with \($end.subtype): \($end.result // "" | .[:200])"
    else empty end'
}

judge_started() {
  transcript "$1" '
    [$calls[]
     | (select(.name == "Skill" and .ok) | .input.skill | ltrimstr("emce-toolbox:")),
       (.text as $text | $marks | to_entries[] | select(.value as $mark | $text | shows($mark)) | .key)]
    | join(" ")' --argjson marks "$(jq -n --arg review "$(mark "$PLUGIN/steps/review.md")" \
    --arg parallel "$(mark "$PLUGIN/steps/parallel.md")" \
    --arg codex "$(mark "$PLUGIN/steps/codex.md")" \
    --arg streams "$(mark "$PLUGIN/contracts/streams.md")" '$ARGS.named')"
}

# A session that goes on to the build skill didn't stop for an answer.
judge_asked() {
  [ "$(transcript "$1" '
    any($calls[]; .name == "AskUserQuestion")
    or ($end.subtype == "success" and ($end.result // "" | contains("?"))
        and (any($calls[]; .name == "Skill" and (.input.skill | endswith("build"))) | not))')" = true ]
}

judge_answered() {
  [ "$(transcript "$1" '$end.subtype == "success" and ($end.result // "") != ""')" = true ]
}

# judge_agents <stream jsonl> <saved session jsonl> <its subagents folder>
# The stream shows neither an agent's effort nor its tools. The transcripts that
# Claude Code saves do.
judge_agents() {
  local stream=$1 saved=$2 folder=$3 why name meta found
  why=$(transcript "$stream" '
    if $init.model | test("opus") then "the session itself runs on \($init.model)"
    elif any($calls[]; .name == "Agent" and (.input.model != null or .input.effort != null))
    then "the session passed a model or effort"
    else empty end')
  [ -n "$why" ] || why=$(transcript "$saved" '
    [$ev[] | select(.type == "assistant") | .effort // empty] | unique
    | if . == ["low"] then empty else "the session itself runs at effort [\(join(", "))], not low" end')
  for name in builder reviewer; do
    [ -z "$why" ] || break
    found=""
    for meta in "$folder"/agent-*.meta.json; do
      [ -f "$meta" ] && [ "$(jq -r .agentType "$meta")" = "emce-toolbox:$name" ] && found=${meta%.meta.json}.jsonl
    done
    if [ -z "$found" ]; then why="the $name did not run"; else why=$(judge_agent "$name" "$found"); fi
  done
  if [ -n "$why" ]; then printf 'wrong: %s\n' "$why"; else printf 'right\n'; fi
}

# judge_agent builder|reviewer <its jsonl>: prints what is wrong, or nothing.
judge_agent() {
  local effort gets has lacks file marks
  case "$1" in
    builder) effort=high gets="habits.md contracts/standard.md harness/shell.md" has="Bash Edit Write" lacks="Agent Task" ;;
    reviewer) effort=xhigh gets="harness/shell.md" has="Bash Read" lacks="Agent Task Edit Write NotebookEdit" ;;
  esac
  marks=$(for file in habits.md contracts/standard.md harness/shell.md; do
    jq -n --arg file "$file" --arg mark "$(mark "$PLUGIN/$file")" '{($file): $mark}'
  done | jq -s add)
  transcript "$2" '
    [$ev[] | select(.type == "assistant" and .message.model != "<synthetic>")] as $turns
    | ([$turns[].message.model] | unique) as $models
    | ([$turns[].effort] | unique) as $efforts
    | [$ev[] | (select(.type == "api-request-shape") | .shape.tools[].name),
               (select(.type == "attachment") | .attachment.addedNames[]?)] as $tools
    | ($gets | split(" ")) as $gets
    | ($ev | texts) as $text
    | [$marks | to_entries[] | .value as $mark | select((.key | IN($gets[])) != ($text | shows($mark))) | .key] as $wrong
    | if $models | length != 1 or (.[0] | startswith("claude-opus-") | not) then "the \($name) ran on \($models)"
      elif $efforts != [$effort] then "the \($name) ran at effort \($efforts)"
      elif ($has | split(" ")) - $tools != [] then "the \($name) lacks \(($has | split(" ")) - $tools)"
      elif ($lacks | split(" ")) - $tools != ($lacks | split(" ")) then "the \($name) has a tool it must not have: \($tools)"
      elif $wrong != [] then "the \($name) \(if $wrong[0] | IN($gets[]) then "did not get" else "got" end) \($wrong[0])"
      else empty end' --arg name "$1" --arg effort "$effort" --arg gets "$gets" \
    --arg has "$has" --arg lacks "$lacks" --argjson marks "$marks"
}

# judge_compaction <the /compact jsonl> <the next step's jsonl> <spec>
judge_compaction() {
  local why
  why=$(transcript "$1" '
    [$ev[] | select(.subtype == "hook_response" and .hook_name == "SessionStart:compact") | .output] as $hooks
    | if any($ev[]; .subtype == "compact_boundary") | not then "it did not compact"
      elif any($hooks[]; contains("Unfinished build in ") and contains("/.claude/worktrees/")
                         and contains("\nTask 1.1: done")) | not
      then "the session did not get its ledger"
      else empty end')
  # A command edits when it commits, or writes and names the code or its tests.
  [ -n "$why" ] || why=$(transcript "$2" '
    def edits: (.name | IN("Edit", "Write", "NotebookEdit", "Agent", "Task"))
      or (.name == "Bash" and (.input.command
          | gsub("[0-9&]*>>? */dev/null|[0-9]>&[0-9]"; "")
          | test("\\bgit\\b.*\\bcommit\\b") or (test("textkit") and test(">|\\btee\\b|\\b(sed|perl) +-[a-z]*i|write|\\bapply\\b"))));
    ([$calls | to_entries[] | select(.value | edits) | .key] | first // ($calls | length)) as $edit
    | $calls[:$edit] as $before
    | if any($before[]; .name == "Skill" and .ok and (.input.skill | ltrimstr("emce-toolbox:")) == "build") | not
      then "it did not load the build skill before its next edit"
      elif any($before[]; .text | shows($mark)) | not then "it did not read the spec before its next edit"
      else empty end' --arg mark "$(mark "$3")")
  if [ -n "$why" ]; then printf 'wrong: %s\n' "$why"; else printf 'right\n'; fi
}

# total_cost <jsonl>...: a resumed session's results include what it cost before.
total_cost() {
  cat "$@" | jq -nRr '[inputs | fromjson? | objects | select(.type == "result")]
    | group_by(.session_id) | map(map(.total_cost_usd // 0) | max) | add // 0
    | . * 100 | round | "$\(. / 100)"'
}
