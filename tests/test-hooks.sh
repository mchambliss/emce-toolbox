# Tests for hooks/ and the startup text. Sourced by tests/emce-toolbox.test.sh.

PLUGIN_NAME=$(jq -r .name "$REPO_ROOT/.claude-plugin/plugin.json")

# hook_plugin: a copy of the plugin with short startup text, in a folder whose
# name holds a space and an &. Prints its path.
hook_plugin() {
  local root="$TEST_TMP/a & b/plugin"
  mkdir -p "$root" || return 1
  cp -R "$REPO_ROOT/hooks" "$REPO_ROOT/bin" "$root/" || return 1
  printf 'Read `@ROOT@/steps/one.md`, then `@ROOT@/steps/two.md`.\n' > "$root/rules.md"
  printf 'Say "done" & mean it.\n\n\tC:\\new\n' > "$root/habits.md"
  printf '%s\n' "$root"
}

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
    | map(split("${CLAUDE_PLUGIN_ROOT}") | join($root))' "$REPO_ROOT/hooks/hooks.json") || return 1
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

# hook_build <working tree>: an unfinished build there.
hook_build() {
  mkdir -p "$1/.toolbox/thing" || return 1
  printf '# Ledger: docs/specs/thing.md\nTask 1.1: done (abc)\n' > "$1/.toolbox/thing/progress.md"
}

test_session_start_prints_the_startup_text() {
  local root source
  root=$(hook_plugin) || return 1
  for source in startup resume clear compact; do
    run_hooks SessionStart "$source" "$root"
    assert_eq "Read \`$TEST_TMP/a & b/plugin/steps/one.md\`, then \`$TEST_TMP/a & b/plugin/steps/two.md\`.

Say \"done\" & mean it.

	C:\\new" "${HOOK_OUT[0]}" "startup text on $source"
  done
}

test_session_start_with_a_file_missing() {
  local root
  root=$(hook_plugin) || return 1
  rm "$root/rules.md"
  run_hooks SessionStart startup "$root"
  assert_contains "${HOOK_OUT[0]}" 'mean it' "habits.md without rules.md"
  rm "$root/habits.md"
  run_hooks SessionStart startup "$root"
  root=$(hook_plugin) || return 1
  rm "$root/habits.md"
  run_hooks SessionStart startup "$root"
  assert_contains "${HOOK_OUT[0]}" '/steps/one.md' "rules.md without habits.md"
}

test_recovery_text_only_after_compaction() {
  local root source
  root=$(hook_plugin) || return 1
  for source in startup resume clear; do
    run_hooks SessionStart "$source" "$root"
    assert_eq 1 "${#HOOK_OUT[@]}" "hooks run on $source"
  done
  run_hooks SessionStart compact "$root"
  assert_eq 2 "${#HOOK_OUT[@]}" "hooks run on compact"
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

test_builder_gets_the_habits() {
  local root
  root=$(hook_plugin) || return 1
  run_hooks SubagentStart "$PLUGIN_NAME:builder" "$root"
  assert_eq 1 "${#HOOK_OUT[@]}" "hooks run for the builder"
  assert_eq SubagentStart "$(printf '%s' "${HOOK_OUT[0]}" | jq -r .hookSpecificOutput.hookEventName)" "hookEventName"
  assert_eq "Say \"done\" & mean it.

	C:\\new" "$(printf '%s' "${HOOK_OUT[0]}" | jq -r .hookSpecificOutput.additionalContext)" "additionalContext"
  rm "$root/habits.md"
  run_hooks SubagentStart "$PLUGIN_NAME:builder" "$root"
  assert_eq "" "${HOOK_OUT[0]}" "output without habits.md"
}

test_other_agents_get_nothing() {
  local root agent
  root=$(hook_plugin) || return 1
  for agent in general-purpose builder "$PLUGIN_NAME:reviewer" "$PLUGIN_NAME:builder-extra" \
    "other:builder" "other-$PLUGIN_NAME:builder"; do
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
  done
}

test_startup_text_budget() {
  local count
  assert_file "$REPO_ROOT/rules.md" && assert_file "$REPO_ROOT/habits.md" || return
  count=$(cat "$REPO_ROOT/rules.md" "$REPO_ROOT/habits.md" | wc -m | tr -d ' ')
  [ "$count" -le 5000 ] || _fail "rules.md and habits.md have $count characters, over 5000"
}

test_text_names_skills_and_agents_by_the_plugins_name() {
  local names
  names=$(cd "$REPO_ROOT" &&
    grep -rhoE '[A-Za-z0-9_-]+:(brainstorm|build|builder|diagnose|foundations|reviewer)\b' \
      rules.md habits.md agents hooks skills steps templates | sort -u)
  assert_contains "$names" "$PLUGIN_NAME:builder" "names in the text"
  assert_eq "" "$(printf '%s\n' "$names" | grep -v "^$PLUGIN_NAME:")" "names of another plugin"
}

# agent_settings <agent>: what its frontmatter fixes, on one line.
agent_settings() {
  awk '/^---$/ { n++; next } n == 1 && /^(name|model|effort|disallowedTools): /' "$REPO_ROOT/agents/$1.md" |
    sort | paste -s -d ';' -
}

test_agents_keep_their_settings() {
  assert_eq "disallowedTools: Agent;effort: high;model: opus;name: builder" "$(agent_settings builder)" builder
  assert_eq "disallowedTools: Agent, Edit, Write, NotebookEdit;effort: xhigh;model: opus;name: reviewer" \
    "$(agent_settings reviewer)" reviewer
}
