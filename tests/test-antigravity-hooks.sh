# Tests for Antigravity's hooks. Sourced by tests/emce-toolbox.test.sh.

# ah_setup: a conversation, in folders whose names hold a space: its log, AH_LOG,
# its artifacts' folder, AH_ARTIFACTS, and the folder its session is in, AH_CWD.
ah_setup() {
  AH_LOG="$TEST_TMP/a b/transcript.jsonl"
  AH_ARTIFACTS="$TEST_TMP/a b/artifacts"
  AH_CWD="$TEST_TMP/a b/session"
  mkdir -p "$AH_ARTIFACTS" "$AH_CWD" && ah_log USER_INPUT hello
}

# ah_log <type> <text>: adds a line to the log.
ah_log() {
  jq -nc --arg type "$1" --arg text "$2" '{type: $type, content: $text}' >> "$AH_LOG"
}

# ah_event: what Antigravity gives a hook before it calls the model.
ah_event() {
  jq -n --arg log "$AH_LOG" --arg artifacts "$AH_ARTIFACTS" --arg cwd "$AH_CWD" \
    '{hookEventName: "PreInvocation", transcriptPath: $log, artifactDirectoryPath: $artifacts, cwd: $cwd}'
}

# ah_run_hook <event name> <event> [<plugin>]: runs the hook as Antigravity does,
# in the plugin's folder with the event on stdin. Sets AH_OUT, and asserts that it
# exits 0.
ah_run_hook() {
  local name=$1 event=$2 plugin=${3:-$ANTIGRAVITY} command
  command=$(jq -er --arg name "$name" '."emce-toolbox"[$name] | select(length == 1)[0].command' "$plugin/hooks.json") ||
    { _fail "no $name hook in $plugin/hooks.json"; return 1; }
  AH_OUT=$(cd "$plugin" && printf '%s' "$event" | PATH="${AH_PATH:-$PATH}" bash -c "$command" 2> /dev/null)
  assert_exit 0 "$?"
}

# ah_run [<event> [<plugin>]]: runs PreInvocation.
ah_run() {
  ah_run_hook PreInvocation "${1-$(ah_event)}" "${2:-$ANTIGRAVITY}"
}

# ah_session_start [<event> [<plugin>]]: runs SessionStart.
ah_session_start() {
  ah_run_hook SessionStart "${1-"{}"}" "${2:-$ANTIGRAVITY}"
}

# ah_told: the message that the hook gives the conversation.
ah_told() {
  printf '%s' "$AH_OUT" | jq -er 'select(keys == ["injectSteps"]).injectSteps
    | select(length == 1)[0] | select(keys == ["systemMessage"]).systemMessage.systemMessage' ||
    _fail "no message in [$AH_OUT]"
}

# ah_not_told <when>: the hook gave the conversation nothing.
ah_not_told() {
  assert_eq '{}' "$AH_OUT" "output $1"
}

test_antigravity_compaction_is_told_once() {
  ah_setup || return 1
  ah_run
  ah_not_told "before any compaction"
  ah_log PLANNER_RESPONSE 'A line of {"type":"CHECKPOINT"} tells of a CHECKPOINT.'
  printf '{"type":"GENERIC","step":{"type":"CHECKPOINT"}}\nCHECKPOINT\n["CHECKPOINT"]\n' >> "$AH_LOG"
  ah_run
  ah_not_told "with only the word in the log"
  ah_log CHECKPOINT summary
  ah_run
  assert_contains "$(ah_told)" "compacted" "the first compaction"
  ah_run
  ah_not_told "at the next call"
  printf '{ "type" : "CHECKPOINT" }\n' >> "$AH_LOG"
  ah_run
  assert_contains "$(ah_told)" "compacted" "the second compaction"
  assert_eq 2 "$(cat "$AH_ARTIFACTS/scratch/emce-toolbox-compactions")" "the saved count"
  ah_run
  ah_not_told "after both"
}

# Rewinding a conversation can take a compaction out of its log.
test_antigravity_compaction_after_a_rewind_is_told() {
  ah_setup || return 1
  ah_log CHECKPOINT first
  cp "$AH_LOG" "$TEST_TMP/rewound" || return 1
  ah_log CHECKPOINT second
  ah_run
  assert_contains "$(ah_told)" "compacted" "two compactions"
  cp "$TEST_TMP/rewound" "$AH_LOG"
  ah_run
  ah_not_told "after the rewind"
  ah_log CHECKPOINT third
  ah_run
  assert_contains "$(ah_told)" "compacted" "a compaction after the rewind"
}

test_antigravity_compaction_tells_of_a_build() {
  local tree
  ah_setup || return 1
  AH_CWD=$(new_repo "$TEST_TMP/a b") || return 1
  tree="$AH_CWD/.worktrees/thing"
  git -C "$AH_CWD" worktree add -q -b thing "$tree" && mkdir -p "$tree/.toolbox/thing" || return 1
  ah_log CHECKPOINT summary
  ah_run
  assert_not_contains "$(ah_told)" '`build`' "what it is told with no build"
  printf '# Ledger: docs/specs/thing.md\nTask 1.1: done (abc)\n' > "$tree/.toolbox/thing/progress.md"
  ah_log CHECKPOINT summary
  ah_run
  assert_contains "$(ah_told)" 'load the `build` skill' "what it is told with a build"
  assert_contains "$(ah_told)" "

Unfinished build in $tree
Spec: docs/specs/thing.md
Ledger: $tree/.toolbox/thing/progress.md

# Ledger: docs/specs/thing.md
Task 1.1: done (abc)" "the build"
}

test_antigravity_compaction_is_told_whatever_else_is_missing() {
  local plugin="$TEST_TMP/plugin" cwd
  ah_setup || return 1
  for cwd in "" "$TEST_TMP/no such folder"; do
    AH_CWD=$cwd
    ah_log CHECKPOINT summary
    ah_run
    assert_contains "$(ah_told)" "compacted" "with the session in [$cwd]"
  done
  cp -R "$ANTIGRAVITY" "$plugin" && rm "$plugin/bin/build-status" || return 1
  AH_CWD=$(new_repo) || return 1
  ah_log CHECKPOINT summary
  ah_run "$(ah_event)" "$plugin"
  assert_contains "$(ah_told)" "compacted" "with no build-status"
  printf 'x\n' > "$AH_ARTIFACTS/scratch/emce-toolbox-compactions"
  ah_run
  assert_contains "$(ah_told)" "compacted" "with a saved count that isn't a number"
}

test_antigravity_hook_that_cannot_read_what_it_needs() {
  local event field plugin="$TEST_TMP/plugin-no-lib"
  ah_setup || return 1
  ah_log CHECKPOINT summary
  for event in '' 'not JSON' '[]' '{}'; do
    ah_run "$event"
    ah_not_told "for the event [$event]"
  done
  for field in transcriptPath artifactDirectoryPath; do
    ah_run "$(ah_event | jq "del(.$field)")"
    ah_not_told "with no $field"
    ah_run "$(ah_event | jq ".$field = [1]")"
    ah_not_told "with a $field that isn't a path"
    ah_run "$(ah_event | jq ".$field += \"/no such\"")"
    ah_not_told "with a $field that isn't there"
  done
  ah_run "$(ah_event | jq '.transcriptPath = .artifactDirectoryPath')"
  ah_not_told "with a folder for a log"
  AH_PATH=$(path_without jq) ah_run
  ah_not_told "with no jq"
  cp -R "$ANTIGRAVITY" "$plugin" && rm "$plugin/lib/hook.sh" || return 1
  ah_run "$(ah_event)" "$plugin"
  ah_not_told "with no lib/hook.sh"
  # Unsaved, the count would look new at every call.
  printf 'x\n' > "$AH_ARTIFACTS/scratch"
  ah_run
  ah_not_told "when it can't save the count"
  rm "$AH_ARTIFACTS/scratch"
  ah_run
  assert_contains "$(ah_told)" "compacted" "once it can"
}

test_antigravity_session_start_disk_check() {
  local told plugin="$TEST_TMP/plugin"
  assert_eq "10" "$(jq -r '[."emce-toolbox".SessionStart[].timeout] | join(",")' "$ANTIGRAVITY/hooks.json")" \
    "SessionStart timeout"

  fake_df 90000000 10000000
  ah_session_start
  told=$(ah_told)
  assert_contains "$told" "10% (9.5 GB free)" "low disk space note"
  assert_contains "$told" '`Run machine-cleanup.`' "low disk space prompt"

  AH_PATH=$(path_without jq) ah_session_start
  ah_not_told "with no jq when disk is low"

  cp -R "$ANTIGRAVITY" "$plugin" && rm "$plugin/bin/disk-check" || return 1
  ah_session_start '{}' "$plugin"
  ah_not_told "with no disk-check"

  cp -R "$ANTIGRAVITY" "$TEST_TMP/plugin-no-lib" && rm "$TEST_TMP/plugin-no-lib/lib/hook.sh" || return 1
  ah_session_start '{}' "$TEST_TMP/plugin-no-lib"
  ah_not_told "with no lib/hook.sh"

  AH_OUT=$(cd "$ANTIGRAVITY" && PATH="$TEST_TMP/no-such-dir" /bin/bash ./hooks/session-start 2> /dev/null)
  assert_exit 0 "$?"
  ah_not_told "with no tools on PATH"

  AH_PATH=$(path_without df) ah_session_start
  ah_not_told "with no df"

  fake_df 85000000 15000000
  ah_session_start
  ah_not_told "with enough disk space"
}

# A subagent's conversation names the conversation that started it as its root.
test_antigravity_disk_note_skips_subagents() {
  fake_df 90000000 10000000
  ah_session_start '{"hookEventName": "SessionStart", "conversationId": "sub", "rootConversationId": "main"}'
  ah_not_told "for a subagent"

  ah_session_start '{"hookEventName": "SessionStart", "conversationId": "main", "rootConversationId": "main"}'
  assert_contains "$(ah_told)" '`Run machine-cleanup.`' "note for a session"
  ah_session_start '{"hookEventName": "SessionStart", "conversationId": "main"}'
  assert_contains "$(ah_told)" '`Run machine-cleanup.`' "note with no root"
  ah_session_start '{"hookEventName": "SessionStart", "conversationId": "", "rootConversationId": "main"}'
  assert_contains "$(ah_told)" '`Run machine-cleanup.`' "note with empty conversationId"
  ah_session_start 'not JSON'
  assert_contains "$(ah_told)" '`Run machine-cleanup.`' "note for an event it can't read"
}

test_antigravity_reviewer_keeps_its_tools() {
  assert_eq "read_file write_file run_command manage_task search_web send_message" \
    "$(awk '/^---$/ { n++; next } n == 1 && /^tools:/ { list = 1; next } n == 1 && list && /^  - / { print $2; next }
      { list = 0 }' "$ANTIGRAVITY/agents/reviewer.md" | paste -s -d ' ' -)" "the reviewer's tools"
}
