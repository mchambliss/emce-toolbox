# Tests for tests/judge.sh and tests/scenarios.sh, on hand-written transcripts in
# the form that Claude Code 2.1.339 writes. Sourced by tests/emce-toolbox.test.sh.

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
