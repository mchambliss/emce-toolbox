# Tests for hooks/ and the startup text. Sourced by tests/emce-toolbox.test.sh.

PLUGIN_NAME=$(jq -r .name "$PLUGIN/.claude-plugin/plugin.json")

# run_hooks <event> <matched value> <plugin root>: runs every hook that
# hooks.json has for them, as Claude Code does: without a shell, with the
# placeholder filled in and the event on stdin. Matchers work as in "Matcher
# patterns" in https://code.claude.com/docs/en/hooks.md. Sets HOOK_OUT to an array of
# their outputs, and asserts that each exits 0. HOOK_PATH and HOOK_CWD replace
# the hook's PATH and the event's cwd.
run_hooks() {
  local commands command arg argv out
  commands=$(jq -c --arg event "$1" --arg value "$2" --arg root "$3" '
    .hooks[$event][]
    | (.matcher // "") as $m
    | select(
        if $m == "" or $m == "*" then true
        elif $m | test("^[A-Za-z0-9_, |-]+$") then any($m | splits(" *[|,] *"); . == $value)
        else $value | test($m) end)
    | .hooks[] | [.command, .args[]]
    | map(split("${CLAUDE_PLUGIN_ROOT}") | join($root))' "$PLUGIN/hooks/hooks.json") || return 1
  HOOK_OUT=()
  while IFS= read -r command; do
    [ -n "$command" ] || continue
    argv=()
    while IFS= read -r arg; do argv+=("$arg"); done < <(printf '%s' "$command" | jq -r '.[]')
    out=$(jq -n --arg cwd "${HOOK_CWD:-$PWD}" '{cwd: $cwd}' |
      CLAUDE_PLUGIN_ROOT="$3" PATH="${HOOK_PATH:-$PATH}" "${argv[@]}" 2> /dev/null)
    assert_exit 0 "$?"
    HOOK_OUT+=("$out")
  done <<< "$commands"
}

test_session_start_prints_the_startup_text() {
  local root source
  root=$(hook_plugin) || return 1
  for source in startup resume clear compact; do
    run_hooks SessionStart "$source" "$root"
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $HOOK_STARTUP)" "${HOOK_OUT[0]}" "startup text on $source"
  done
}

test_session_start_with_a_file_missing() {
  local root gone file rest
  for gone in $HOOK_STARTUP; do
    root=$(hook_plugin) || return 1
    rm "$root/$gone"
    run_hooks SessionStart startup "$root"
    rest=""
    for file in $HOOK_STARTUP; do [ "$file" = "$gone" ] || rest+="$file "; done
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $rest)" "${HOOK_OUT[0]}" "startup text without $gone"
  done
  for file in $HOOK_STARTUP; do rm -f "$root/$file"; done
  run_hooks SessionStart startup "$root"
  assert_eq "" "${HOOK_OUT[0]}" "startup text without any file"
}

test_recovery_text_only_after_compaction() {
  local root source out
  root=$(hook_plugin) || return 1
  fake_command df "printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk1 1000 500 500 50%% /\n'"
  for source in startup resume clear fork; do
    run_hooks SessionStart "$source" "$root"
    for out in "${HOOK_OUT[@]}"; do
      assert_not_contains "$out" "compacted" "recovery text on $source"
    done
  done
  run_hooks SessionStart compact "$root"
  assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on compact"
  assert_contains "${HOOK_OUT[1]}" "compacted" "recovery text on compact"
}

test_disk_check_runs_on_startup_and_clear_only() {
  local root source
  root=$(hook_plugin) || return 1
  assert_eq "10" "$(jq -r '[.hooks.SessionStart[] | select(.matcher == "startup|clear") | .hooks[].timeout] | join(",")' "$PLUGIN/hooks/hooks.json")" \
    "disk-check timeout"

  fake_command df "printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk1 100000000 90000000 10000000 90%% /\n'"
  for source in startup clear; do
    run_hooks SessionStart "$source" "$root"
    assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on $source"
    assert_contains "${HOOK_OUT[1]}" "Disk space is low on this machine: free disk space is down to 10% (9.5 GB free)." "disk note on $source"
    assert_contains "${HOOK_OUT[1]}" 'Run machine-cleanup.' "disk note prompt on $source"
  done
  for source in resume fork; do
    run_hooks SessionStart "$source" "$root"
    assert_eq 1 "${#HOOK_OUT[@]}" "hooks run on $source"
  done
  run_hooks SessionStart compact "$root"
  assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on compact"
  assert_not_contains "${HOOK_OUT[1]}" "Disk space is low" "no disk note on compact"

  fake_command df "printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk1 100000000 85000000 15000000 85%% /\n'"
  for source in startup clear; do
    run_hooks SessionStart "$source" "$root"
    assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on $source"
    assert_eq "" "${HOOK_OUT[1]}" "no disk note on $source with enough space"
  done

  HOOK_PATH="$TEST_TMP/no-such-dir" run_hooks SessionStart startup "$root"
  assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on startup without tools"
  assert_eq "" "${HOOK_OUT[1]}" "no disk note without df"
}

test_recovery_text_with_a_build() {
  local root repo
  root=$(hook_plugin) || return 1
  repo=$(new_repo) || return 1
  hook_build "$repo"
  mkdir "$repo/sub"
  cd "$repo/sub" || return 1
  run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[1]}" "\`$PLUGIN_NAME:build\`" "the skill to load"
  assert_contains "${HOOK_OUT[1]}" "

Unfinished build in $repo
Spec: docs/specs/thing.md
Ledger: $repo/.toolbox/thing/progress.md

# Ledger: docs/specs/thing.md
Task 1.1: done (abc)" "the build"
}

# In a worktree session of the desktop app, hooks run in the main checkout.
test_recovery_text_follows_the_session_directory() {
  local root repo linked="$TEST_TMP/linked tree"
  root=$(hook_plugin) || return 1
  repo=$(new_repo) || return 1
  git -C "$repo" worktree add -q -b linked "$linked" || return 1
  hook_build "$linked"
  cd "$repo" || return 1
  HOOK_CWD="$linked" run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[1]}" "Unfinished build in $linked" "from the worktree"
  run_hooks SessionStart compact "$root"
  assert_not_contains "${HOOK_OUT[1]}" "Unfinished build" "from the main checkout"
}

test_recovery_text_without_a_build() {
  local root repo
  root=$(hook_plugin) || return 1
  repo=$(new_repo) || return 1
  run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[1]}" "compacted" "outside a git repository"
  assert_not_contains "${HOOK_OUT[1]}" "$PLUGIN_NAME:build" "outside a git repository"
  cd "$repo" || return 1
  run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[1]}" "compacted" "no build"
  hook_build "$repo"
  rm "$root/bin/build-status"
  run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[1]}" "compacted" "no build-status"
}

# Claude Code cuts one hook's output over 10,000 characters to a preview.
test_recovery_text_with_a_long_ledger() {
  local root repo
  root=$(hook_plugin) || return 1
  repo=$(new_repo) || return 1
  hook_build "$repo"
  printf '%*s\n' 12000 x >> "$repo/.toolbox/thing/progress.md"
  cd "$repo" || return 1
  run_hooks SessionStart compact "$root"
  [ "${#HOOK_OUT[1]}" -lt 10000 ] || _fail "recovery text has ${#HOOK_OUT[1]} characters"
  assert_contains "${HOOK_OUT[1]}" "Read each ledger in full." "recovery text"
}

# hook_field <field>: that field of the first hook's hookSpecificOutput.
hook_field() {
  printf '%s' "${HOOK_OUT[0]}" | jq -r ".hookSpecificOutput.$1"
}

# hook_agent_gets <agent> <file>...: asserts that the agent gets these files of
# hook_plugin's, in order, each with the others missing in turn, and nothing
# without them.
hook_agent_gets() {
  local agent=$1 root gone file rest
  shift
  root=$(hook_plugin) || return 1
  run_hooks SubagentStart "$agent" "$root"
  assert_eq 1 "${#HOOK_OUT[@]}" "hooks run for $agent"
  assert_eq SubagentStart "$(hook_field hookEventName)" "hookEventName for $agent"
  assert_eq "$(hook_join "$@")" "$(hook_field additionalContext)" "what $agent gets"
  for gone in "$@"; do
    root=$(hook_plugin) || return 1
    rm "$root/$gone"
    run_hooks SubagentStart "$agent" "$root"
    rest=()
    for file in "$@"; do [ "$file" = "$gone" ] || rest+=("$file"); done
    if [ "${#rest[@]}" -eq 0 ]; then
      assert_eq "" "${HOOK_OUT[0]}" "output for $agent without $gone"
    else
      assert_eq "$(hook_join "${rest[@]}")" "$(hook_field additionalContext)" "what $agent gets without $gone"
    fi
  done
  for file in "$@"; do rm -f "$root/$file"; done
  run_hooks SubagentStart "$agent" "$root"
  assert_eq "" "${HOOK_OUT[0]}" "output for $agent without any file"
}

test_builder_gets_habits_the_standard_and_the_shell_rule() {
  hook_agent_gets "$PLUGIN_NAME:builder" habits.md contracts/standard.md harness/shell.md
}

test_reviewer_gets_the_shell_rule() {
  hook_agent_gets "$PLUGIN_NAME:reviewer" harness/shell.md
}

test_other_agents_get_nothing() {
  local root agent
  root=$(hook_plugin) || return 1
  for agent in general-purpose builder reviewer "$PLUGIN_NAME:builder-extra" "$PLUGIN_NAME:reviewer-extra" \
    "other:builder" "other:reviewer" "other-$PLUGIN_NAME:builder"; do
    run_hooks SubagentStart "$agent" "$root"
    assert_eq 0 "${#HOOK_OUT[@]}" "hooks run for $agent"
  done
}

test_hooks_without_jq_or_any_tool() {
  local root repo path
  root=$(hook_plugin) || return 1
  repo=$(new_repo) || return 1
  hook_build "$repo"
  cd "$repo" || return 1
  path=$(path_without jq) || return 1
  HOOK_PATH="$path" run_hooks SessionStart compact "$root"
  assert_contains "${HOOK_OUT[0]}" "/steps/one.md" "startup text without jq"
  assert_contains "${HOOK_OUT[1]}" "Unfinished build in $repo" "recovery text without jq"
  for path in "$path" "$TEST_TMP/no-such-dir"; do
    HOOK_PATH="$path" run_hooks SessionStart compact "$root"
    assert_contains "${HOOK_OUT[0]}" "mean it" "startup text, PATH=$path"
    assert_contains "${HOOK_OUT[1]}" "compacted" "recovery text, PATH=$path"
    HOOK_PATH="$path" run_hooks SubagentStart "$PLUGIN_NAME:builder" "$root"
    assert_contains "${HOOK_OUT[0]}" "mean it" "builder's habits, PATH=$path"
    HOOK_PATH="$path" run_hooks SubagentStart "$PLUGIN_NAME:reviewer" "$root"
    assert_contains "${HOOK_OUT[0]}" "plain" "reviewer's shell rule, PATH=$path"
  done
}

# hook_budget <plugin> <characters> <file>...: those startup files of the plugin
# hold no more characters than that.
hook_budget() {
  local plugin=$1 budget=$2 file files=() count
  shift 2
  for file in "$@"; do
    assert_file "$plugin/$file" || return
    files+=("$plugin/$file")
  done
  count=$(cat "${files[@]}" | wc -m | tr -d ' ')
  [ "$count" -le "$budget" ] || _fail "the startup text of $plugin has $count characters, over $budget"
}

test_startup_text_budget() {
  # shellcheck disable=SC2086 # the list is split into its files
  hook_budget "$PLUGIN" 7000 $HOOK_STARTUP
  # shellcheck disable=SC2086
  hook_budget "$CODEX" 8000 $HOOK_CODEX_STARTUP
}

test_text_names_skills_and_agents_by_the_plugins_name() {
  local names
  names=$(cd "$PLUGIN" &&
    grep -rhoE '[A-Za-z0-9_-]+:(brainstorm|build|builder|diagnose|foundations|reviewer)\b' \
      rules.md habits.md contracts harness agents hooks skills steps templates | sort -u)
  assert_contains "$names" "$PLUGIN_NAME:builder" "names in the text"
  assert_eq "" "$(printf '%s\n' "$names" | grep -v "^$PLUGIN_NAME:")" "names of another plugin"
}

# agent_settings <agent>: what its frontmatter fixes, on one line.
agent_settings() {
  awk '/^---$/ { n++; next } n == 1 && /^(name|model|effort|disallowedTools): /' "$PLUGIN/agents/$1.md" |
    sort | paste -s -d ';' -
}

test_agents_keep_their_settings() {
  assert_eq "disallowedTools: Agent;effort: high;model: opus;name: builder" "$(agent_settings builder)" builder
  assert_eq "disallowedTools: Agent, Edit, NotebookEdit;effort: xhigh;model: opus;name: reviewer" \
    "$(agent_settings reviewer)" reviewer
}
