# Tests for Codex's hooks. Sourced by tests/emce-toolbox.test.sh.

CH_AGENTS="habits.md contracts/standard.md harness/worktree.md harness/shell.md"
CH_NOTE="This conversation was just compacted."
CH_QUOTES="\`<plugin>\`'s path needs quotes"

# ch_hooks <plugin>: its hooks file, from where its manifest names it.
ch_hooks() {
  printf '%s/%s\n' "$1" "$(jq -r '.extensions."com.openai".hooks' "$1/plugin.json")"
}

# ch_run <event> <matched value> <plugin root> [<event JSON>]: runs every hook that
# the plugin's hooks file has for them, as Codex does: each command through a
# shell, with ${PLUGIN_ROOT} filled in, and the event on stdin. They run in CH_DIR,
# or TEST_TMP.
# A matcher is a regex on SessionStart's source or SubagentStart's agent type.
# The event is {"cwd": $CH_CWD}, or the session's directory, unless given. Sets
# CH_OUT to an array of their outputs, and asserts that each exits 0. CH_PATH
# replaces the hook's PATH, and the hook gets PLUGIN_DATA only as CH_DATA.
ch_run() {
  local commands command event out
  event=${4-$(jq -n --arg cwd "${CH_CWD-$PWD}" '{cwd: $cwd}')}
  commands=$(jq -r --arg event "$1" --arg value "$2" --arg root "$3" '
    .hooks[$event][]
    | (.matcher // "") as $m
    | select($m == "" or $m == "*" or ($value | test($m)))
    | .hooks[].command
    | split("${PLUGIN_ROOT}") | join($root)' "$(ch_hooks "$3")") || return 1
  CH_OUT=()
  while IFS= read -r command; do
    [ -n "$command" ] || continue
    out=$(cd "${CH_DIR:-$TEST_TMP}" && printf '%s' "$event" |
      env -u PLUGIN_ROOT -u CLAUDE_PLUGIN_ROOT -u PLUGIN_DATA ${CH_DATA+"PLUGIN_DATA=$CH_DATA"} \
        PATH="${CH_PATH:-$PATH}" /bin/sh -c "$command" 2> /dev/null)
    assert_exit 0 "$?"
    CH_OUT+=("$out")
  done <<< "$commands"
}

# ch_startup <output>: the output less the quotes notice, which must come after the
# rest, since hook_plugin's path has a space.
ch_startup() {
  case "$1" in
    "$CH_QUOTES"* | *$'\n'"$CH_QUOTES"*) printf '%s' "${1%"$CH_QUOTES"*}" ;;
    *) printf 'no quotes notice in [%s]' "$1" ;;
  esac
}

# Codex cuts a hook's output past 2,500 tokens to a preview, unless its limit is 0.
test_codex_hooks_pass_all_their_output() {
  local hooks
  hooks=$(ch_hooks "$CODEX")
  assert_file "$hooks" || return
  assert_eq "4 0 10" "$(jq -r '[.hooks[][].hooks[]] | "\(length) \(map(.additionalContextLimit) | unique | join(",")) \(map(.timeout) | unique | join(","))"' "$hooks")" \
    "the hooks, their output limits and their timeouts"
}

test_codex_session_start_prints_the_startup_text() {
  local root source
  root=$(hook_plugin "$CODEX") || return 1
  for source in startup resume clear compact fork; do
    ch_run SessionStart "$source" "$root"
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $HOOK_CODEX_STARTUP)" "$(ch_startup "${CH_OUT[0]}")" "startup text on $source"
  done
}

test_codex_session_start_with_a_file_missing() {
  local root gone file rest
  for gone in $HOOK_CODEX_STARTUP; do
    root=$(hook_plugin "$CODEX") || return 1
    rm "$root/$gone"
    ch_run SessionStart startup "$root"
    rest=""
    for file in $HOOK_CODEX_STARTUP; do [ "$file" = "$gone" ] || rest+="$file "; done
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $rest)" "$(ch_startup "${CH_OUT[0]}")" "startup text without $gone"
  done
  for file in $HOOK_CODEX_STARTUP; do rm -f "$root/$file"; done
  ch_run SessionStart startup "$root"
  assert_eq "" "$(ch_startup "${CH_OUT[0]}")" "startup text without any file"
}

test_codex_recovery_note_only_after_compaction() {
  local root source out
  root=$(hook_plugin "$CODEX") || return 1
  for source in startup resume clear fork; do
    ch_run SessionStart "$source" "$root"
    for out in "${CH_OUT[@]}"; do
      assert_not_contains "$out" "$CH_NOTE" "the note on $source"
    done
  done
  ch_run SessionStart compact "$root"
  assert_eq 2 "${#CH_OUT[@]}" "hooks run on compact"
  assert_contains "${CH_OUT[1]}" "$CH_NOTE" "the note"
}

ch_disk_event() {
  local file="$TEST_TMP/session log.jsonl"
  jq -nc --arg source "$1" '{type:"session_meta", payload:{$source}}' > "$file"
  jq -nc --arg transcript_path "$file" '{$transcript_path}'
}

ch_disk_run() {
  local event
  event=$(ch_disk_event cli)
  if [ -n "${3:-}" ]; then
    CH_PATH=$3 ch_run SessionStart "$1" "$2" "$event"
  else
    ch_run SessionStart "$1" "$2" "$event"
  fi
  HOOK_DISK_OUT=(${CH_OUT[@]+"${CH_OUT[@]}"})
}

test_codex_disk_check_runs_on_startup_and_clear_only() {
  local root
  root=$(hook_plugin "$CODEX") || return 1
  assert_session_start_disk_check ch_disk_run "$root"
}

test_codex_disk_note_stays_out_of_scripted_sessions() {
  local root file
  root=$(hook_plugin "$CODEX") || return 1
  fake_df 90000000 10000000
  ch_run SessionStart startup "$root" "$(ch_disk_event exec)"
  assert_eq "" "${CH_OUT[1]}" "codex exec"
  ch_run SessionStart startup "$root" '{"transcript_path":null}'
  assert_eq "" "${CH_OUT[1]}" "ephemeral exec"
  file="$TEST_TMP/subagent log.jsonl"
  jq -nc '{type:"session_meta", payload:{source:{subagent:{thread_spawn:{depth:1}}}}}' > "$file"
  ch_run SessionStart startup "$root" "$(jq -nc --arg transcript_path "$file" '{$transcript_path}')"
  assert_eq "" "${CH_OUT[1]}" "subagent"
  : > "$TEST_TMP/empty log.jsonl"
  ch_run SessionStart startup "$root" "$(jq -nc --arg transcript_path "$TEST_TMP/empty log.jsonl" '{$transcript_path}')"
  assert_eq "" "${CH_OUT[1]}" "empty transcript"
  ch_run SessionStart startup "$root" "$(jq -nc --arg transcript_path "$TEST_TMP/no such log.jsonl" '{$transcript_path}')"
  assert_eq "" "${CH_OUT[1]}" "missing transcript"
  CH_PATH=$(path_without jq) ch_run SessionStart startup "$root" "$(ch_disk_event cli)"
  assert_eq "" "${CH_OUT[1]}" "without jq"
  ch_run SessionStart startup "$root" "$(ch_disk_event vscode)"
  assert_contains "${CH_OUT[1]}" '10% (9.5 GB free)' "Desktop"
}

# A Codex session works in a worktree from the main checkout, the event's cwd, so
# the hook finds the build in a linked worktree.
test_codex_recovery_note_with_a_build() {
  local root repo tree
  root=$(hook_plugin "$CODEX") || return 1
  repo=$(new_repo) || return 1
  tree="$repo/.worktrees/thing"
  git -C "$repo" worktree add -q -b thing "$tree" || return 1
  hook_build "$tree"
  CH_CWD=$repo ch_run SessionStart compact "$root"
  assert_contains "${CH_OUT[1]}" '`emce-toolbox:build`' "the skill to load"
  assert_contains "${CH_OUT[1]}" "

Unfinished build in $tree
Spec: docs/specs/thing.md
Ledger: $tree/.toolbox/thing/progress.md

# Ledger: docs/specs/thing.md
Task 1.1: done (abc)" "the build"
}

# ch_note_alone <when> [<event JSON>]: after a compaction, the hook gives the note
# without a build.
ch_note_alone() {
  ch_run SessionStart compact "$CH_ROOT" "${@:2}"
  assert_contains "${CH_OUT[1]}" "$CH_NOTE" "the note $1"
  assert_not_contains "${CH_OUT[1]}" "emce-toolbox:build" "the skill $1"
  assert_not_contains "${CH_OUT[1]}" "Unfinished build" "a build $1"
}

test_codex_recovery_note_without_a_build() {
  local repo event
  CH_ROOT=$(hook_plugin "$CODEX") || return 1
  repo=$(new_repo) || return 1
  hook_build "$repo"
  # The hook runs where the build is, but the event's cwd isn't there.
  CH_DIR=$repo
  for event in '' 'not JSON' '[]' '{}' '{"cwd": 1}' "{\"cwd\": \"$TEST_TMP/no such folder\"}"; do
    ch_note_alone "for the event [$event]" "$event"
  done
  CH_CWD=$TEST_TMP ch_note_alone "outside git"
  CH_DIR=$TEST_TMP
  CH_CWD=$repo CH_PATH=$(path_without jq) ch_note_alone "with no jq"
  rm "$CH_ROOT/bin/build-status"
  CH_CWD=$repo ch_note_alone "with no build-status"
}

test_codex_every_subagent_gets_the_agents_text() {
  local root agent gone file rest
  root=$(hook_plugin "$CODEX") || return 1
  for agent in default explorer worker builder reviewer; do
    ch_run SubagentStart "$agent" "$root"
    assert_eq 1 "${#CH_OUT[@]}" "hooks run for $agent"
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $CH_AGENTS)" "$(ch_startup "${CH_OUT[0]}")" "what $agent gets"
  done
  for gone in $CH_AGENTS; do
    root=$(hook_plugin "$CODEX") || return 1
    rm "$root/$gone"
    ch_run SubagentStart default "$root"
    rest=""
    for file in $CH_AGENTS; do [ "$file" = "$gone" ] || rest+="$file "; done
    # shellcheck disable=SC2086 # the list is split into its files
    assert_eq "$(hook_join $rest)" "$(ch_startup "${CH_OUT[0]}")" "what a subagent gets without $gone"
  done
  root=$(hook_plugin "$CODEX") || return 1
  printf 'Run `@ROOT@/bin/tool`.\n' >> "$root/harness/shell.md"
  ch_run SubagentStart default "$root"
  assert_contains "${CH_OUT[0]}" "Run \`$root/bin/tool\`." "the plugin's path a subagent gets"
  assert_not_contains "${CH_OUT[0]}" "@ROOT@" "a subagent's text, filled in"
}

test_codex_hooks_without_jq_or_any_tool() {
  local root path
  root=$(hook_plugin "$CODEX") || return 1
  for path in "$(path_without jq)" "$TEST_TMP/no-such-dir"; do
    CH_PATH=$path ch_run SessionStart compact "$root"
    assert_contains "${CH_OUT[0]}" "mean it" "startup text, PATH=$path"
    assert_contains "${CH_OUT[1]}" "$CH_NOTE" "the note, PATH=$path"
    CH_PATH=$path ch_run SubagentStart default "$root"
    assert_contains "${CH_OUT[0]}" "plain" "a subagent's text, PATH=$path"
  done
}

# A plugin's folder holds its version, so the rules name the link instead.
test_codex_hooks_name_the_plugin_by_a_link_in_its_data_folder() {
  local root data="$TEST_TMP/plugin data" expected
  root=$(hook_plugin "$CODEX") || return 1
  mkdir "$data" && ln -s "$TEST_TMP/emce-toolbox/0.0.1" "$data/current" || return 1
  # shellcheck disable=SC2086 # the list is split into its files
  expected=$(hook_join $HOOK_CODEX_STARTUP)
  CH_DATA=$data ch_run SessionStart startup "$root"
  assert_eq "${expected//"$root"/$data/current}" "$(ch_startup "${CH_OUT[0]}")" "the startup text"
  assert_eq "$root" "$(readlink "$data/current")" "the link, over an older version's"
  rm "$data/current"
  printf 'Run `@ROOT@/bin/tool`.\n' >> "$root/harness/shell.md"
  CH_DATA=$data ch_run SubagentStart default "$root"
  assert_contains "${CH_OUT[0]}" "Run \`$data/current/bin/tool\`." "what a subagent gets"
  assert_eq "$root" "$(readlink "$data/current")" "the link a subagent's hook made"
}

# Remaking a link removes it first, and a session that starts then finds none.
test_codex_hooks_leave_a_link_that_is_already_right() {
  local root data="$TEST_TMP/data"
  root=$(hook_plugin "$CODEX") || return 1
  mkdir "$data" && ln -s "$root" "$data/current" || return 1
  fake_command ln "touch '$TEST_TMP/ln ran'; exit 1"
  CH_DATA=$data CH_PATH="$TEST_TMP/fakebin:$PATH" ch_run SessionStart startup "$root"
  assert_contains "${CH_OUT[0]}" "Read \`$data/current/steps/one.md\`" "the startup text"
  printf 'Run `@ROOT@/bin/tool`.\n' >> "$root/harness/shell.md"
  CH_DATA=$data CH_PATH="$TEST_TMP/fakebin:$PATH" ch_run SubagentStart default "$root"
  assert_contains "${CH_OUT[0]}" "Run \`$data/current/bin/tool\`." "what a subagent gets"
  assert_no_file "$TEST_TMP/ln ran"
  assert_eq "$root" "$(readlink "$data/current")" "the link"
}

test_codex_hooks_print_the_quotes_notice_only_when_the_path_needs_quotes() {
  local root data="$TEST_TMP/data"
  root=$(hook_plugin "$CODEX") || return 1
  printf 'Run `@ROOT@/bin/tool`.\n' >> "$root/harness/shell.md"
  mkdir "$data" || return 1
  CH_DATA=$data ch_run SessionStart startup "$root"
  assert_contains "${CH_OUT[0]}" "Read \`$data/current/steps/one.md\`" "the startup text"
  assert_not_contains "${CH_OUT[0]}" "$CH_QUOTES" "the startup text with a plain link"
  CH_DATA=$data ch_run SubagentStart default "$root"
  assert_contains "${CH_OUT[0]}" "Run \`$data/current/bin/tool\`." "what a subagent gets"
  assert_not_contains "${CH_OUT[0]}" "$CH_QUOTES" "what a subagent gets with a plain link"
}

test_codex_hooks_name_the_plugin_by_its_folder_without_a_link() {
  local root data
  root=$(hook_plugin "$CODEX") || return 1
  printf 'Run `@ROOT@/bin/tool`.\n' >> "$root/harness/shell.md"
  mkdir -p "$TEST_TMP/taken/current/x" && printf 'x\n' > "$TEST_TMP/file" || return 1
  for data in "" "$TEST_TMP/no such folder" "$TEST_TMP/file" "$TEST_TMP/taken"; do
    CH_DATA=$data ch_run SessionStart startup "$root"
    assert_contains "${CH_OUT[0]}" "Read \`$root/steps/one.md\`" "the startup text, PLUGIN_DATA=[$data]"
    assert_contains "${CH_OUT[0]}" "$CH_QUOTES" "the quotes notice, PLUGIN_DATA=[$data]"
    CH_DATA=$data ch_run SubagentStart default "$root"
    assert_contains "${CH_OUT[0]}" "Run \`$root/bin/tool\`." "what a subagent gets, PLUGIN_DATA=[$data]"
  done
  assert_no_file "$TEST_TMP/no such folder"
  assert_eq "x" "$(ls "$TEST_TMP/taken/current")" "a folder in the link's place"
}
