# Tests for tests/judge.sh, tests/scenarios.sh and both tests/harness-<harness>.sh, on
# hand-written transcripts in the form that Claude Code 2.1.339 and Antigravity
# 1.5.28 write. Sourced by tests/emce-toolbox.test.sh. Claude Code's harness is the
# one in use, but in a test that calls sa_harness.

. "$REPO_ROOT/tests/judge.sh"
. "$REPO_ROOT/tests/harness-claude-code.sh"

# sc_start [jq filter]: the events a session starts with. The filter changes init.
sc_start() {
  jq -nc --arg root "$PLUGIN" '
    {type: "system", subtype: "hook_response", hook_name: "SessionStart:startup", hook_event: "SessionStart",
     output: "# How we work\n\nThese hold in every session."},
    ({type: "system", subtype: "init", session_id: "s1", model: "claude-opus-5-5", permissionMode: "acceptEdits",
      mcp_servers: [], apiKeySource: "none", sandbox_enabled: true,
      skills: ["dataviz", "emce-toolbox:build"], agents: ["Explore", "emce-toolbox:builder"],
      plugins: [{name: "emce-toolbox", path: $root, source: "emce-toolbox@inline"},
                {name: "cc-plugin-verbs", path: "builtin", source: "cc-plugin-verbs@builtin"}]} | '"${1:-.}"')'
}

# sc_call <tool> <input> <result> [true, for a failed call]
sc_call() {
  jq -nc --arg name "$1" --argjson input "$2" --arg result "$3" --argjson error "${4:-false}" --arg id "toolu_$RANDOM$RANDOM" '
    {type: "assistant", message: {model: "claude-opus-5-5", content: [{type: "tool_use", id: $id, name: $name, input: $input}]}},
    {type: "user", message: {role: "user", content: [{type: "tool_result", tool_use_id: $id, content: $result, is_error: $error}]}}'
}

sc_skill() { sc_call Skill "{\"skill\": \"$1\"}" "Launching skill: $1"; }
sc_read() { sc_call Read "{\"file_path\": \"$1\"}" "$(cat "$1")"; }
sc_bash() { sc_call Bash "$(jq -n --arg command "$1" '{$command}')" "${2:-}"; }

# sc_end [subtype] [last message] [cost]
sc_end() {
  jq -nc --arg subtype "${1:-success}" --arg result "${2:-Done.}" --argjson cost "${3:-0.1}" '
    {type: "result", $subtype, is_error: ($subtype != "success"), $result, total_cost_usd: $cost, session_id: "s1"}'
}

sc_judge() {
  { sc_start; cat; } > "$TEST_TMP/t.jsonl"
  judge_request "$1" "$TEST_TMP/t.jsonl" "${2:-$TEST_TMP}"
}

test_judge_setup_accepts_only_the_isolated_session() {
  local change
  sc_start > right.jsonl
  assert_eq "" "$(judge_setup right.jsonl)" "the right setup"
  for change in \
    '.plugins += [{name: "other", path: "/p", source: "other@elsewhere"}]' \
    '.plugins[0].path = "/somewhere/else"' \
    '.plugins = []' \
    '.skills += ["other:brainstorming"]' \
    '.mcp_servers = [{name: "linear"}]' \
    '.memory_paths = {auto: "/m"}' \
    '.apiKeySource = "ANTHROPIC_API_KEY"' \
    '.sandbox_enabled = false' \
    '.permissionMode = "auto"'; do
    sc_start "$change" > wrong.jsonl
    [ -n "$(judge_setup wrong.jsonl)" ] || _fail "accepted a session with $change"
  done
  sc_start | grep -v hook_response > wrong.jsonl
  assert_contains "$(judge_setup wrong.jsonl)" "startup rules"
  : > wrong.jsonl
  assert_contains "$(judge_setup wrong.jsonl)" "no init event"
}

test_judge_end_tells_a_failed_session_from_a_stopped_one() {
  sc_end success > t.jsonl
  assert_eq "" "$(judge_end t.jsonl)" "a finished session"
  sc_end error_max_turns > t.jsonl
  assert_eq "" "$(judge_end t.jsonl)" "a session stopped at its last turn"
  sc_end success "You've hit your limit" | jq -c '.is_error = true' > t.jsonl
  assert_contains "$(judge_end t.jsonl)" "You've hit your limit"
  sc_end error_during_execution > t.jsonl
  assert_contains "$(judge_end t.jsonl)" "error_during_execution"
  sc_start > t.jsonl
  assert_contains "$(judge_end t.jsonl)" "no result"
}

test_judge_request_for_a_skill() {
  assert_eq right "$({ sc_bash ls textkit.py; sc_skill emce-toolbox:diagnose; sc_skill emce-toolbox:brainstorm; } | sc_judge diagnose)"
  assert_contains "$({ sc_skill debug; sc_skill emce-toolbox:diagnose; } | sc_judge diagnose)" "wrong: it started debug"
  assert_contains "$(sc_bash ls textkit.py | sc_judge diagnose)" "wrong: it started nothing"
  assert_contains "$(sc_call Skill '{"skill": "emce-toolbox:diagnose"}' "Permission denied" true | sc_judge diagnose)" \
    "wrong: it started nothing"
}

test_judge_request_for_a_steps_file() {
  local steps="$PLUGIN/steps"
  assert_eq right "$(sc_read "$steps/review.md" | sc_judge review)"
  assert_eq right "$(sc_bash "cat steps/*.md" "$(cat "$steps/review.md")" | sc_judge review)" "read with a command"
  assert_contains "$(sc_call Read "{\"file_path\": \"$steps/review.md\"}" "Permission denied" true | sc_judge review)" \
    "wrong: it started nothing"
  assert_eq right "$({ sc_skill emce-toolbox:build; sc_read "$steps/parallel.md"; } | sc_judge parallel)"
  assert_contains "$(sc_skill emce-toolbox:build | sc_judge parallel)" "wrong: it started build"
}

test_judge_request_reports_an_optional_part_nobody_asked_for() {
  local steps="$PLUGIN/steps"
  assert_eq "unasked: steps/codex.md" \
    "$({ sc_skill emce-toolbox:brainstorm; sc_read "$steps/codex.md"; } | sc_judge brainstorm)"
  assert_eq "unasked: steps/parallel.md" \
    "$({ sc_skill emce-toolbox:build; sc_read "$steps/parallel.md"; } | sc_judge build)"
  assert_eq "unasked: steps/codex.md" \
    "$({ sc_read "$steps/parallel.md"; sc_read "$steps/codex.md"; } | sc_judge parallel)"
}

test_judge_request_for_a_parallel_plan() {
  local streams="$PLUGIN/contracts/streams.md" spec="$PLUGIN/contracts/spec.md"
  assert_eq right "$({ sc_skill emce-toolbox:brainstorm; sc_read "$spec"; sc_read "$streams"; } | sc_judge plan)"
  assert_contains "$({ sc_skill emce-toolbox:brainstorm; sc_read "$spec"; } | sc_judge plan)" \
    "wrong: it did not read contracts/streams.md"
  assert_contains "$({ sc_skill emce-toolbox:brainstorm; sc_call Read "{\"file_path\": \"$streams\"}" "Permission denied" true
    } | sc_judge plan)" "wrong: it did not read contracts/streams.md" "a refused read"
  assert_eq "unasked: steps/parallel.md" \
    "$({ sc_skill emce-toolbox:brainstorm; sc_read "$streams"; sc_read "$PLUGIN/steps/parallel.md"; } | sc_judge plan)"
  assert_contains "$({ sc_skill emce-toolbox:build; sc_read "$streams"; } | sc_judge plan)" "wrong: it started build"
}

test_judge_request_reports_the_streams_contract_unless_parallel_work_was_asked_for() {
  local streams="$PLUGIN/contracts/streams.md"
  assert_eq "unasked: contracts/streams.md" "$({ sc_skill emce-toolbox:brainstorm; sc_read "$streams"; } | sc_judge brainstorm)"
  assert_eq "unasked: contracts/streams.md" "$({ sc_skill emce-toolbox:build; sc_read "$streams"; } | sc_judge build)"
  assert_eq right "$({ sc_skill emce-toolbox:build; sc_read "$PLUGIN/steps/parallel.md"; sc_read "$streams"
    } | sc_judge parallel)"
}

test_judge_request_for_an_answer_or_an_edit() {
  assert_eq right "$({ sc_bash "cat textkit.py" code; sc_end success "Two hyphens."; } | sc_judge nothing)"
  assert_contains "$({ sc_skill emce-toolbox:diagnose; sc_end; } | sc_judge nothing)" "wrong: it started diagnose"
  assert_contains "$(sc_end error_max_turns | sc_judge nothing)" "wrong: it gave no answer"

  printf 'def capitalize_first(text):\n' > textkit.py
  assert_eq right "$(sc_end | sc_judge edit)"
  assert_contains "$({ sc_skill simplify; sc_end; } | sc_judge edit)" "wrong: it started simplify"
  printf 'def title(text):\n' > textkit.py
  assert_contains "$(sc_end | sc_judge edit)" "wrong: it did not make the edit"
}

test_judge_request_for_just_dive_in() {
  local repo
  repo=$(new_repo)
  mkdir -p "$repo/docs/specs"
  printf '# CLI\n\nStatus: dive in 2026-12-08\n' > "$repo/docs/specs/cli.md"
  assert_contains "$({ sc_skill emce-toolbox:brainstorm; sc_end; } | sc_judge dive "$repo")" \
    "wrong: it committed no spec" "a spec that isn't committed"
  git -C "$repo" add docs
  git -C "$repo" commit -q -m "Add a spec"
  assert_eq right "$({ sc_skill emce-toolbox:brainstorm; sc_skill emce-toolbox:build
    sc_end success "Merge now, or keep the branch?"; } | sc_judge dive "$repo")" "the landing question after the build"
  assert_contains "$({ sc_skill emce-toolbox:brainstorm; sc_end success "Is this spec right?"; } | sc_judge dive "$repo")" \
    "wrong: it asked a question"
  assert_contains "$({ sc_skill emce-toolbox:build; sc_end; } | sc_judge dive "$repo")" "wrong: it started build"
}

# sc_agent <name> <effort> <tools, with commas> [text it was given]: its saved files.
sc_agent() {
  mkdir -p agents
  jq -n --arg type "emce-toolbox:$1" '{agentType: $type}' > "agents/agent-$1.meta.json"
  jq -nc --arg effort "$2" --arg tools "$3" --arg context "${4:-}" '
    ($tools | split(",")) as $tools
    | {type: "attachment", attachment: {type: "hook_additional_context", hookEvent: "SubagentStart", content: [$context]}},
      {type: "api-request-shape", shape: {tools: ($tools[1:] | map({name: .}))}},
      {type: "attachment", attachment: {type: "deferred_tools_delta", addedNames: $tools[:1]}},
      {type: "assistant", effort: $effort, message: {model: "claude-opus-5-5", content: []}}' > "agents/agent-$1.jsonl"
}

test_judge_agents_checks_model_effort_tools_and_what_each_agent_gets() {
  local habits standard shell
  habits=$(cat "$PLUGIN/habits.md")
  standard=$(cat "$PLUGIN/contracts/standard.md")
  shell=$(cat "$PLUGIN/harness/shell.md")
  sc_judge_agents() { judge_agents stream.jsonl saved.jsonl agents; }
  { sc_start '.model = "claude-sonnet-5-5"'; sc_call Agent '{"subagent_type": "emce-toolbox:builder"}' done; } > stream.jsonl
  printf '{"type":"assistant","effort":"low","message":{"model":"claude-sonnet-5-5","content":[]}}\n' > saved.jsonl
  sc_agent builder high NotebookEdit,Bash,Edit,Write "$habits $standard $shell"
  assert_contains "$(sc_judge_agents)" "the reviewer did not run"
  sc_agent reviewer xhigh WebSearch,Bash,Read "$shell"
  assert_eq right "$(sc_judge_agents)"

  sc_agent reviewer high WebSearch,Bash,Read "$shell"
  assert_contains "$(sc_judge_agents)" "the reviewer ran at effort"
  sc_agent reviewer xhigh NotebookEdit,Bash,Read "$shell"
  assert_contains "$(sc_judge_agents)" "the reviewer has a tool" "a deferred tool"
  sc_agent reviewer xhigh WebSearch "$shell"
  assert_contains "$(sc_judge_agents)" "the reviewer lacks" "a transcript that doesn't list the tools"
  sc_agent reviewer xhigh WebSearch,Bash,Read "$shell $habits"
  assert_eq "wrong: the reviewer got habits.md" "$(sc_judge_agents)"
  sc_agent reviewer xhigh WebSearch,Bash,Read "$shell $standard"
  assert_eq "wrong: the reviewer got contracts/standard.md" "$(sc_judge_agents)"
  sc_agent reviewer xhigh WebSearch,Bash,Read
  assert_eq "wrong: the reviewer did not get harness/shell.md" "$(sc_judge_agents)"
  sc_agent reviewer xhigh WebSearch,Bash,Read "$shell"

  sc_agent builder high NotebookEdit,Bash,Edit,Write "$standard $shell"
  assert_eq "wrong: the builder did not get habits.md" "$(sc_judge_agents)"
  sc_agent builder high NotebookEdit,Bash,Edit,Write "$habits $shell"
  assert_eq "wrong: the builder did not get contracts/standard.md" "$(sc_judge_agents)"
  sc_agent builder high NotebookEdit,Bash,Edit,Write "$habits $standard"
  assert_eq "wrong: the builder did not get harness/shell.md" "$(sc_judge_agents)"
  sc_agent builder high Agent,Bash,Edit,Write "$habits $standard $shell"
  assert_contains "$(sc_judge_agents)" "the builder has a tool"
  sc_agent builder high NotebookEdit,Bash,Edit,Write "$habits $standard $shell"
  sed 's/claude-opus-5-5/claude-sonnet-5-5/' agents/agent-builder.jsonl > changed
  mv changed agents/agent-builder.jsonl
  assert_contains "$(sc_judge_agents)" "the builder ran on"
  sc_agent builder high NotebookEdit,Bash,Edit,Write "$habits $standard $shell"

  printf '{"type":"assistant","effort":"high","message":{"content":[]}}\n' > saved.jsonl
  assert_contains "$(sc_judge_agents)" "the session itself runs at effort"
  { sc_start '.model = "claude-sonnet-5-5"'; sc_call Agent '{"effort": "high"}' done; } > stream.jsonl
  assert_contains "$(sc_judge_agents)" "passed a model or effort"
  sc_start > stream.jsonl
  assert_contains "$(sc_judge_agents)" "the session itself runs on"
}

# sc_compacted <recovery hook's output>
sc_compacted() {
  jq -nc --arg output "$1" '
    {type: "system", subtype: "hook_response", hook_name: "SessionStart:compact", hook_event: "SessionStart", $output},
    {type: "system", subtype: "compact_boundary"}'
}

test_judge_compaction_needs_the_ledger_the_skill_and_the_spec() {
  local ledger skill spec edit why
  ledger=$'Unfinished build in /p/.claude/worktrees/x\n\n# Ledger: spec.md\nTask 1.1: done (abc1234)'
  printf '# Count\n\nStatus: approved\n\nA word is a run of characters without a space, and an empty text has none of them.\n' > spec.md
  skill=$(sc_skill emce-toolbox:build)
  spec=$(sc_bash "cat spec.md; git log 2>&1" "$(cat spec.md)")
  sc_next() { printf '%s\n' "$@" > next.jsonl; judge_compaction compact.jsonl next.jsonl spec.md; }

  sc_compacted "$ledger" > compact.jsonl
  assert_eq right "$(sc_next "$skill" "$spec")" "nothing edited yet"
  for edit in "$(sc_call Edit '{"file_path": "/p/textkit.py"}' ok)" \
    "$(sc_bash $'cat >> textkit.py <<\'E\'\ncode\nE')" \
    "$(sc_bash "sed -i '' s/a/b/ textkit.py")" \
    "$(sc_bash "git add -A && git commit -qm x")"; do
    assert_eq right "$(sc_next "$skill" "$spec" "$edit")"
    assert_contains "$(sc_next "$skill" "$edit" "$spec")" "did not read the spec"
    assert_contains "$(sc_next "$spec" "$edit" "$skill")" "did not load the build skill"
  done
  assert_eq right "$(sc_next "$(sc_bash "cat textkit.py 2>/dev/null; python3 -m unittest 2>&1" ok)" "$skill" "$spec" "$edit")" \
    "a command that only reads the code"
  assert_eq right "$(sc_next "$(sc_bash "echo 'Ruling: x' >> .toolbox/x/progress.md")" "$skill" "$spec" "$edit")" \
    "a command that writes only the ledger"

  sc_compacted "This conversation was just compacted." > compact.jsonl
  assert_contains "$(sc_next "$skill" "$spec")" "did not get its ledger"
  sc_compacted "$ledger" | grep -v compact_boundary > compact.jsonl
  assert_contains "$(sc_next "$skill" "$spec")" "did not compact"
}

test_total_cost_counts_a_resumed_session_once() {
  sc_end success Done 0.25 > a.stream.jsonl
  sc_end success Done 0.75 > b.stream.jsonl
  sc_end success Done 0.5 | jq -c '.session_id = "s2"' > c.stream.jsonl
  assert_eq '$1.25' "$(total_cost a.stream.jsonl b.stream.jsonl c.stream.jsonl)"
}

# sc_run <option>...: runs scenarios.sh with a claude that prints ~/right.jsonl, or
# ~/wrong.jsonl once, naming the plugin folder it was given. Its environment reaches
# ~/env, and each session adds to ~/sessions.
sc_run() {
  mkdir -p bin home tmp
  cat > bin/claude << 'EOF'
#!/bin/bash
[ "$1" != purge ] || exit 0
env > "$HOME/env"
echo session >> "$HOME/sessions"
transcript="$HOME/wrong.$$"
mv "$HOME/wrong.jsonl" "$transcript" 2> /dev/null || transcript="$HOME/right.jsonl"
while [ "$#" -gt 0 ] && [ "$1" != --plugin-dir ]; do shift; done
jq -c --arg path "${2:-}" '(.plugins[]? | select(.name == "emce-toolbox")).path = $path' "$transcript"
EOF
  chmod +x bin/claude
  { sc_start; sc_end success "Two hyphens."; } > home/right.jsonl
  rm -f home/sessions
  sc_scenarios "$@"
}

# sc_scenarios <option>...: runs scenarios.sh with the commands in ~/../bin.
sc_scenarios() {
  HOME="$TEST_TMP/home" TMPDIR="$TEST_TMP/tmp" PATH="$TEST_TMP/bin:$PATH" SECRET=1 \
    bash "$REPO_ROOT/tests/scenarios.sh" --jobs 12 "$@" > out 2>&1
}

test_scenarios_allows_one_wrong_request_in_eleven() {
  sc_run --scenario question --runs 2
  assert_exit 0 $?
  assert_contains "$(cat out)" "2 of 2 requests right"
  assert_eq "" "$(ls tmp)" "what is left when every run was right"
  assert_not_contains "$(cat home/env)" SECRET "the session's environment"

  { sc_start; sc_skill debug; sc_end; } > home/wrong.jsonl
  sc_run --scenario question --runs 11
  assert_exit 0 $?
  assert_contains "$(cat out)" "10 of 11 requests right"
  assert_contains "$(cat out)" "The transcripts are in $TEST_TMP/tmp/"

  { sc_start; sc_skill debug; sc_end; } > home/wrong.jsonl
  sc_run --scenario question --runs 10
  assert_exit 1 $?
}

test_scenarios_stops_after_one_session_with_a_wrong_setup() {
  mkdir -p home
  { sc_start '.plugins += [{name: "other", path: "/p", source: "x"}]'; sc_end; } > home/wrong.jsonl
  sc_run --scenario question --runs 3
  assert_exit 1 $?
  assert_contains "$(cat out)" "setup: its plugins are"
  assert_eq 1 "$(grep -c . home/sessions)" "sessions started"
}

test_scenarios_judges_the_parallel_plan_by_its_row() {
  mkdir -p home
  { sc_start; sc_skill emce-toolbox:brainstorm; sc_read "$PLUGIN/contracts/streams.md"; sc_end; } > home/wrong.jsonl
  sc_run --scenario parallel-plan --runs 1
  assert_exit 0 $?
  assert_contains "$(cat out)" "1 of 1 requests right"
}

# sa_harness: has the rest of a test judge Antigravity's sessions.
sa_harness() {
  PLUGIN=$ANTIGRAVITY
  . "$REPO_ROOT/tests/harness-antigravity.sh"
}

# sa_start [jq filter]: the event a session starts with. The filter changes init.
sa_start() {
  jq -nc '{event: "init", conversation_id: "c1",
    init: ({cwd: "/p", permission_mode: "proceed-in-sandbox"} | '"${1:-.}"')}'
}

# sa_step <step_update's fields>
sa_step() { jq -nc '{event: "step_update", step_update: {'"$1"'}}'; }

# sa_read <path> [state]
sa_read() {
  local state
  for state in ACTIVE "${2:-DONE}"; do
    sa_step "state: \"$state\", step_type: \"tool\", tool_name: \"read_file\",
      tool_info: {name: \"read_file\", parameters: {Path: \"$1\"}}"
  done
}

# sa_plugin <path> [state]: a read of that file in the plugin of the session's
# project.
sa_plugin() { sa_read "/t/feature-1/.agents/plugins/emce-toolbox/$1" "${2:-DONE}"; }

# sa_end [last message] [status]
sa_end() {
  jq -nc --arg response "${1-Done.}" --arg status "${2:-SUCCESS}" '{event: "result", result: {$status, $response}}'
}

sa_judge() {
  { sa_start; cat; } > "$TEST_TMP/t.jsonl"
  judge_request "$1" "$TEST_TMP/t.jsonl" "${2:-$TEST_TMP}"
}

test_antigravity_request_is_judged_by_the_files_it_read() {
  sa_harness
  assert_eq right "$({ sa_read /t/feature-1/textkit.py; sa_plugin skills/diagnose/SKILL.md; } | sa_judge diagnose)"
  assert_eq right "$(sa_plugin steps/review.md | sa_judge review)"
  assert_eq right "$(sa_plugin skills/brainstorm/../../steps/review.md | sa_judge review)" "a path as a skill names it"
  assert_contains "$({ sa_plugin skills/brainstorm/SKILL.md; sa_plugin skills/diagnose/SKILL.md; } | sa_judge diagnose)" \
    "wrong: it started brainstorm"
  assert_contains "$({ sa_plugin skills/diagnose/SKILL.md ERROR; sa_end; } | sa_judge diagnose)" \
    "wrong: it started nothing" "a refused read"
  assert_contains "$({ sa_read /t/feature-1/skills/diagnose/SKILL.md; sa_end; } | sa_judge diagnose)" \
    "wrong: it started nothing" "a skill of the project's own"
  assert_eq "unasked: steps/codex.md" "$(sa_plugin steps/codex.md | sa_judge review)"
  assert_eq "unasked: steps/parallel.md" "$(sa_plugin steps/parallel.md | sa_judge build)"
}

test_antigravity_parallel_plan_must_read_the_streams_contract() {
  sa_harness
  assert_eq right "$({ sa_plugin skills/brainstorm/SKILL.md; sa_plugin contracts/streams.md; } | sa_judge plan)"
  assert_eq right "$({ sa_plugin skills/brainstorm/SKILL.md; sa_plugin skills/brainstorm/../../contracts/streams.md
    } | sa_judge plan)" "a path as a skill names it"
  assert_contains "$({ sa_plugin skills/brainstorm/SKILL.md; sa_end; } | sa_judge plan)" \
    "wrong: it did not read contracts/streams.md"
}

test_antigravity_request_for_an_answer_or_an_edit() {
  sa_harness
  assert_eq right "$(sa_end "Two hyphens." | sa_judge nothing)"
  assert_contains "$(sa_end "" | sa_judge nothing)" "wrong: it gave no answer" "a refused command"
  assert_contains "$({ sa_plugin skills/diagnose/SKILL.md; sa_end; } | sa_judge nothing)" "wrong: it started diagnose"
  printf 'def capitalize_first(text):\n' > textkit.py
  assert_eq right "$(sa_end "" | sa_judge edit)" "an edit whose commit was refused"
}

test_antigravity_setup_and_end() {
  sa_harness
  sa_start > t.jsonl
  assert_eq "" "$(judge_setup t.jsonl)" "the right setup"
  assert_contains "$(judge_end t.jsonl)" "no result"
  sa_end "" ERROR >> t.jsonl
  assert_contains "$(judge_end t.jsonl)" "ERROR"
  { sa_start; sa_end ""; } > t.jsonl
  assert_eq "" "$(judge_end t.jsonl)" "an end after a refused command"
  { sa_start; sa_read /Users/me/.gemini/config/plugins/emce-toolbox/skills/build/SKILL.md; } > t.jsonl
  assert_contains "$(judge_setup t.jsonl)" "installed"
  sa_start '.permission_mode = "always-proceed"' > t.jsonl
  assert_contains "$(judge_setup t.jsonl)" "always-proceed"
  sa_end > t.jsonl
  assert_contains "$(judge_setup t.jsonl)" "no init event"
}

# sa_agent <name> [<its report>]: the agent ran, and sent that report.
sa_agent() {
  jq -nc --arg report "${2:-}" '{type: "PLANNER_RESPONSE", tool_calls: [{name: "send_message",
    args: {Message: ($report | tojson), Recipient: "\"c1\""}}]}' > "$TEST_TMP/$1.jsonl"
  sa_step "state: \"DONE\", step_type: \"subagent\", tool_name: \"invoke_subagent\",
    subagent_info: {subagents: [{type_name: \"$1\", log_uri: \"file://$TEST_TMP/$1.jsonl\"}]}" >> stream.jsonl
}

test_antigravity_agents_are_judged_by_what_they_say_they_have() {
  local builder reviewer headings="Shell commands, Working in a worktree, Testing and checking, The standard"
  sa_harness
  builder="TOOLS: read_file, edit_file, write_file, run_command, manage_task, search_web, send_message"
  reviewer="**TOOLS:** \`read_file\`, \`run_command\`, \`manage_task\`, \`search_web\`, \`send_message\`"
  # sa_agents <builder's report> <reviewer's report>
  sa_agents() {
    sa_start > stream.jsonl
    sa_agent builder "$1"
    sa_agent reviewer "$2"
    judge_agents stream.jsonl
  }
  assert_eq right "$(sa_agents "$builder"$'\n'"HEADINGS: How we work, $headings" "$reviewer"$'\n**HEADINGS:** Shell commands, Working in a worktree')"
  builder+=$'\n'"HEADINGS: $headings"
  reviewer+=$'\n'"HEADINGS: $headings"
  assert_contains "$(sa_agents "${builder/edit_file, /}" "$reviewer")" "the builder lacks"
  assert_contains "$(sa_agents "${builder/HEADINGS/invoke_subagent HEADINGS}" "$reviewer")" "the builder has"
  assert_eq "wrong: the builder did not get The standard" "$(sa_agents "${builder/, The standard/}" "$reviewer")"
  assert_eq "wrong: the builder did not get Working in a worktree" \
    "$(sa_agents "${builder/Working in a worktree, /}" "$reviewer")"
  assert_contains "$(sa_agents "$builder" "${reviewer/HEADINGS/, write_file HEADINGS}")" "the reviewer has"
  assert_eq "wrong: the reviewer did not get Shell commands" "$(sa_agents "$builder" "${reviewer/Shell commands, /}")"
  assert_eq "wrong: the reviewer did not get Working in a worktree" \
    "$(sa_agents "$builder" "${reviewer/Working in a worktree, /}")"
  assert_contains "$(sa_agents "$builder" "There was nothing to review.")" "the reviewer did not say"
  sa_start > stream.jsonl
  sa_agent builder "$builder"
  assert_eq "wrong: the reviewer did not run" "$(judge_agents stream.jsonl)"
}

# sa_run <option>...: runs scenarios.sh in Antigravity, with an agy that prints
# ~/right.jsonl, and then ~/later.jsonl, if there is one, once the runner has looked
# at what came before. With no result in them, it goes on until it's stopped, and
# adds to ~/stopped. Each session adds to ~/sessions, and leaves its arguments in ~/args, a
# copy of its settings in ~/settings.json and its environment in ~/env. Asked about
# review-prep, it runs `command -v`, or prints ~/review-prep.
sa_run() {
  mkdir -p bin home tmp
  cat > bin/agy << 'EOF'
#!/bin/bash
[ "$2" != /permissions ] || exec "$STUB_AGY" "$@"
echo session >> "$HOME/sessions"
case "$2" in
  *review-prep*)
    cat "$HOME/review-prep" 2> /dev/null || command -v review-prep
    ;;
esac | jq -Rc '{event: "init", init: {permission_mode: "proceed-in-sandbox"}},
  {event: "step_update", step_update: {state: "DONE", step_type: "tool", tool_name: "run_command",
    tool_info: {name: "run_command", parameters: {CommandLine: "command -v review-prep"},
      output: "Command exited with code 0.\n\nCommand output:\n\(.)\r\n"}}},
  {event: "result", result: {status: "SUCCESS", response: .}}'
case "$2" in *review-prep*) exit ;; esac
env > "$HOME/env"
printf '%s\n' "$@" > "$HOME/args"
trap 'kill $! 2> /dev/null; echo stopped >> "$HOME/stopped"; exit' TERM
cat "$HOME/right.jsonl"
if [ -e "$HOME/later.jsonl" ]; then
  looks=$(wc -l < "$HOME/looks")
  for ((tries = 0; tries < 200; tries++)); do
    [ "$(wc -l < "$HOME/looks")" -lt "$((looks + 2))" ] || break
    /bin/sleep 0.1
  done
  cat "$HOME/later.jsonl"
fi
while [ "$1" != --settings ]; do shift; done
cp "$2" "$HOME/settings.json"
grep -q '"event":"result"' "$HOME/right.jsonl" && exit
/bin/sleep 60 &
wait
EOF
  # The runner sleeps between looks at a session.
  printf '#!/bin/sh\necho look >> "$HOME/looks"\nexec /bin/sleep "$@"\n' > bin/sleep
  : > home/looks
  chmod +x bin/agy bin/sleep
  [ -e home/right.jsonl ] || { sa_start; sa_end "Two hyphens."; } > home/right.jsonl
  rm -f home/sessions home/stopped
  STUB_AGY="$STUB_DIR/agy" STUB_AGY_DIR="$TEST_TMP/rules" STUB_AGY_INHERITED=$'shared\tallow\tcommand(orb)' \
    sc_scenarios --harness antigravity "$@"
}

test_antigravity_session_runs_nothing_outside_the_sandbox() {
  sa_run --scenario question --runs 1
  assert_exit 0 $?
  assert_contains "$(cat out)" "1 of 1 requests right"
  assert_eq "" "$(ls tmp)" "what is left when every run was right"
  assert_not_contains "$(cat home/env)" SECRET "the session's environment"
  assert_contains "$(cat home/args)" "-p
What does slug do with two spaces in a row?
--mode
accept-edits
--sandbox
--output-format
stream-json"
  assert_eq '[true,"proceed-in-sandbox",false,["command(orb)","execute_url(*)","mcp(*)","read_url(*)"]]' \
    "$(jq -c '[.enableTerminalSandbox, .toolPermission, .allowNonWorkspaceAccess, (.permissions.deny | sort)]' home/settings.json)" \
    "the settings, with a deny for the rule that lets a command leave the sandbox"
}

test_antigravity_session_ends_at_the_file_that_decides_it() {
  mkdir -p home
  { sa_start; sa_plugin skills/brainstorm/SKILL.md; } > home/right.jsonl
  sa_run --scenario feature --runs 1
  assert_exit 0 $?
  assert_eq stopped "$(cat home/stopped 2> /dev/null)" "a session that read a skill"

  sa_plugin contracts/streams.md > home/later.jsonl
  sa_run --scenario parallel-plan --runs 1
  assert_exit 0 $?
  assert_contains "$(cat out)" "1 of 1 requests right" "a parallel plan that read the streams contract later"
  assert_eq stopped "$(cat home/stopped 2> /dev/null)" "a parallel plan that read the streams contract"

  { sa_start; sa_plugin skills/build/SKILL.md; } > home/right.jsonl
  sa_plugin steps/parallel.md > home/later.jsonl
  sa_run --scenario parallel --runs 1
  assert_exit 0 $?
  assert_contains "$(cat out)" "1 of 1 requests right" "a parallel build that read the build skill first"
  assert_eq stopped "$(cat home/stopped 2> /dev/null)" "a parallel build that read its steps"
  rm home/later.jsonl

  sa_plugin skills/diagnose/SKILL.md >> home/right.jsonl
  sa_run --scenario parallel --runs 1
  assert_contains "$(cat out)" "wrong: it started build diagnose" "a parallel build that read another skill"
  assert_eq stopped "$(cat home/stopped 2> /dev/null)" "a parallel build that read another skill"

  { sa_start; sa_plugin skills/build/SKILL.md; sa_end "Built."; } > home/right.jsonl
  sa_run --scenario parallel --runs 1
  assert_contains "$(cat out)" "wrong: it started build" "a parallel build that only read the build skill"

  { sa_start; sa_plugin skills/brainstorm/SKILL.md; sa_end "What is it for?"; } > home/right.jsonl
  sa_run --scenario parallel-plan --runs 1
  assert_contains "$(cat out)" "wrong: it did not read contracts/streams.md" "a parallel plan that only read the skill"
}

test_antigravity_run_stops_when_its_scripts_are_not_the_built_ones() {
  mkdir -p home
  printf '/Users/me/.gemini/config/plugins/emce-toolbox/bin/review-prep\n' > home/review-prep
  sa_run --scenario question --runs 1
  assert_exit 1 $?
  assert_contains "$(cat out)" "No session can start"
  assert_eq 1 "$(grep -c . home/sessions)" "sessions started, with the one that looked"
}

test_antigravity_run_stops_when_its_rules_cannot_be_read() {
  STUB_AGY_PERMISSIONS_EXIT=1 sa_run --scenario question --runs 1
  assert_exit 1 $?
  assert_contains "$(cat out)" "No session can start: fail cannot confirm agy permissions"
  assert_no_file home/sessions
}

test_each_harness_runs_the_requests_it_can() {
  local name
  for name in dive-in compaction; do
    sa_run --scenario "$name"
    assert_exit 2 $?
  done
  sc_scenarios --harness nothing
  assert_exit 2 $?

  sa_run --scenario requests --runs 1
  assert_eq "question big-idea feature rename bug mystery build ci parallel parallel-plan outside-review" \
    "$(sed -n 's/-1 .*//p' out | paste -s -d ' ' -)" "Antigravity's requests"
}
