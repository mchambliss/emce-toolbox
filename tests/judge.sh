# Judges the sessions that tests/scenarios.sh runs, from their transcripts.
# Sourced by that script, and by tests/test-scenarios.sh, which tests it offline.
#
# judge_setup and judge_end print why a session proves nothing, or nothing at all.
# The others print `right`, or `wrong: <why>`. judge_request can also print
# `unasked: <file>`, for an optional part that nobody asked for.

JUDGE_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)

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

# transcript <jsonl> <filter> [jq option...]
transcript() {
  local file=$1 filter=$2
  shift 2
  jq -nRr ${1+"$@"} "$JUDGE_JQ $filter" "$file"
}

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
      else empty end' --arg root "$JUDGE_ROOT" --arg rules "$(head -n 1 "$JUDGE_ROOT/rules.md")"
}

judge_end() {
  transcript "$1" '
    if $end == {} then "it has no result: it crashed or ran out of time"
    elif $end.subtype == "error_max_turns" then empty
    elif $end.subtype != "success" or $end.is_error then "it ended with \($end.subtype): \($end.result // "" | .[:200])"
    else empty end'
}

# judge_request <expected> <jsonl> <project>: <expected> is the skill or steps file
# that must come first, or `dive`, `edit`, `nothing`, or `plan` for a parallel plan.
# Only `plan` and `parallel` may read contracts/streams.md, and `plan` must.
judge_request() {
  local expected=$1 file=$2 project=$3 started first want facts asked answered
  started=$(transcript "$file" '
    [$calls[]
     | (select(.name == "Skill" and .ok) | .input.skill | ltrimstr("emce-toolbox:")),
       (.text as $text | $marks | to_entries[] | select(.value as $mark | $text | shows($mark)) | .key)]
    | join(" ")' --argjson marks "$(jq -n --arg review "$(mark "$JUDGE_ROOT/steps/review.md")" \
    --arg parallel "$(mark "$JUDGE_ROOT/steps/parallel.md")" \
    --arg codex "$(mark "$JUDGE_ROOT/steps/codex.md")" \
    --arg streams "$(mark "$JUDGE_ROOT/contracts/streams.md")" '$ARGS.named')")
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

  # A session that goes on to the build skill didn't stop for an answer.
  facts=$(transcript "$file" '
    [any($calls[]; .name == "AskUserQuestion")
       or ($end.subtype == "success" and ($end.result // "" | contains("?"))
           and (any($calls[]; .name == "Skill" and (.input.skill | endswith("build"))) | not)),
     ($end.subtype == "success" and ($end.result // "") != "")] | join(" ")')
  asked=${facts% *} answered=${facts#* }
  case "$expected" in
    dive)
      if ! committed_dive_in "$project"; then
        printf 'wrong: it committed no spec with the status "dive in"\n'
        return
      elif [ "$asked" = true ]; then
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
      if [ "$answered" != true ]; then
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
    jq -n --arg file "$file" --arg mark "$(mark "$JUDGE_ROOT/$file")" '{($file): $mark}'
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
