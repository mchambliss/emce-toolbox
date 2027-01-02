# Tests for `bin/agy-review`. Sourced by tests/emce-toolbox.test.sh.

# The spec's settings object, with <common dir> for the git common directory.
AR_SPEC='{"agentMode":"","enableTerminalSandbox":true,"toolPermission":"proceed-in-sandbox","disableSlashCommands":false,"modelProvider":"","allowNonWorkspaceAccess":false,"permissions":{"allow":["read_file(<common dir>)"],"ask":[],"deny":["write_file(*)","read_url(*)","execute_url(*)","mcp(*)"]}}'
AR_SIGNED_OUT='Error: Please sign in to view available models. Launch the CLI without arguments to sign in.'
AR_UNCONFIRMED='fail cannot confirm agy permissions'
AR_TAB=$'\t'
USAGE_LINE='usage: agy-review --check | --prompt <file> --out <file>.md [--resume <conversation>]'

# ar_setup: the fake agy first on PATH, recording into $STUB_AGY_DIR, and a
# repository with a review folder. The script probes the real sandbox.
ar_setup() {
  PATH="$TEST_TMP/stubbin:$SAFE_PATH"
  hash -r
  export TMPDIR="$TEST_TMP/tmp"
  mkdir -p "$TMPDIR"
  AR_SYS_TMP=$(cd /tmp && pwd -P)
  export STUB_AGY_DIR="$TEST_TMP/agy"
  AR_PLUGIN=$PLUGIN
  if ! mkdir "$TEST_TMP/stubbin" || ! ln -s "$STUB_DIR/agy" "$TEST_TMP/stubbin/agy" \
    || ! ar_use_repo "$(new_repo)"; then
    _fail "ar_setup"
    return 1
  fi
}

# ar_use_repo <repo>: makes <repo> AR_REPO and AR_CWD, with the review folder
# AR_DIR holding prompt-1.md.
ar_use_repo() {
  [ -n "$1" ] || return 1
  AR_REPO=$1
  AR_CWD=$1
  AR_DIR="$1/.toolbox/doc"
  mkdir -p "$AR_DIR" && printf 'Review this.\n' > "$AR_DIR/prompt-1.md"
}

# ar_on <system>: exits the test, with a NOTE, unless it runs on <system>.
ar_on() {
  [ "$(uname)" = "$1" ] && return 0
  printf '  NOTE: skipped, needs %s\n' "$1"
  exit 0
}

# ar_private_tmp <review folder>: the temp folder of its reviews on Linux.
ar_private_tmp() {
  printf '%s/agy-review-%s\n' "$TEST_TMP/tmp" "$(printf '%s' "$1" | cksum | cut -d ' ' -f 1)"
}

# ar_temp_rules: the temp allow rules of a review into $AR_DIR, one per line.
ar_temp_rules() {
  if [ "$(uname)" = Linux ]; then
    printf 'read_file(%s)\n' "$(ar_private_tmp "$AR_DIR")"
  else
    printf 'read_file(%s)\n' "$AR_SYS_TMP" "$TEST_TMP/tmp"
  fi
}

# ar_call_allows <n>: stub call <n>'s allow rules, one per line.
ar_call_allows() {
  jq -r '.permissions.allow[]' "$STUB_AGY_DIR/$1.settings"
}

# ar_mask: hides the number in a private temp folder's name, which --check
# takes from its process id.
ar_mask() {
  sed 's/agy-review-[0-9]*)$/agy-review-N)/'
}

# ar_run <args>: runs agy-review from $AR_CWD; sets AR_OUT and AR_RC, and
# asserts that stdout is one line.
ar_run() {
  AR_OUT=$(cd "$AR_CWD" && bash "$AR_PLUGIN/bin/agy-review" "$@")
  AR_RC=$?
  assert_eq 1 "$(printf '%s\n' "$AR_OUT" | wc -l | tr -d ' ')" "stdout lines"
}

# ar_review [args]: a run of prompt-1.md into gemini-1.md in $AR_DIR.
ar_review() {
  ar_run --prompt "$AR_DIR/prompt-1.md" --out "$AR_DIR/gemini-1.md" "$@"
}

ar_count() {
  cat "$STUB_AGY_DIR/count" 2> /dev/null || printf '0\n'
}

# ar_listing_calls: the numbers of the stub calls whose prompt is /permissions.
ar_listing_calls() {
  local n=1 count
  count=$(ar_count)
  while [ "$n" -le "$count" ]; do
    if [ "$(cat "$STUB_AGY_DIR/$n.prompt" 2> /dev/null)" = /permissions ]; then
      printf '%s\n' "$n"
    fi
    n=$((n + 1))
  done
}

# ar_review_call: the numbers of the stub calls that are neither `models` nor
# a listing.
ar_review_call() {
  local n=1 count
  count=$(ar_count)
  while [ "$n" -le "$count" ]; do
    if [ "$(head -n 1 "$STUB_AGY_DIR/$n.args")" != models ] \
      && [ "$(cat "$STUB_AGY_DIR/$n.prompt" 2> /dev/null)" != /permissions ]; then
      printf '%s\n' "$n"
    fi
    n=$((n + 1))
  done
}

# ar_args <n>: stub call <n>'s arguments, joined by spaces.
ar_args() {
  paste -sd ' ' - < "$STUB_AGY_DIR/$1.args"
}

# ar_denies <n> <rule>: true when stub call <n>'s settings deny <rule>.
ar_denies() {
  jq -e --arg r "$2" 'any(.permissions.deny[]; . == $r)' "$STUB_AGY_DIR/$1.settings" > /dev/null
}

ar_expect_ok() {
  assert_eq "$1" "$AR_OUT"
  assert_exit 0 "$AR_RC"
}

ar_expect_fail() {
  assert_eq "$1" "$AR_OUT"
  assert_exit 1 "$AR_RC"
}

# ar_empty <file>: fails unless <file> exists and is empty.
ar_empty() {
  [ -f "$1" ] && [ ! -s "$1" ] || _fail "not an empty file: $1"
}

test_agy_review_check_ok() {
  ar_setup || return 0
  ar_run --check
  ar_expect_ok ok
  assert_eq 2 "$(ar_count)" "stub calls"
  assert_eq models "$(ar_args 1)" "first call"
  assert_eq 2 "$(ar_listing_calls)" "listing call"
  assert_eq "-p <prompt> --settings <settings>" "$(ar_args 2)" "listing arguments"
  assert_eq "read_file($AR_REPO/.git)
$(ar_temp_rules | ar_mask)" "$(ar_call_allows 2 | ar_mask)" "listing allows"
  assert_eq "" "$(ar_review_call)" "no review ran"
}

test_agy_review_runs_agy() {
  ar_setup || return 0
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_eq "-p <prompt> --model gemini-4-neon-high --sandbox --settings <settings> --output-format json" \
    "$(ar_args "$(ar_review_call)")" "review arguments"
  assert_eq "1" "$(cat "$STUB_AGY_DIR/$(ar_review_call).no_disk_check")" "disk check suppressed"
  assert_eq "Verdict: approved" "$(cat "$AR_DIR/gemini-1.md")"
  jq . "$AR_DIR/gemini-1.json" > /dev/null || _fail "gemini-1.json doesn't parse"
  assert_eq "$AR_OUT" "$(tail -n 1 "$AR_DIR/gemini-1.log")" "log's last line"
}

test_agy_review_settings() {
  ar_setup || return 0
  ar_review
  local file want
  file="$STUB_AGY_DIR/$(ar_review_call).settings"
  want=$(printf '%s' "$AR_SPEC" | jq -S --arg c "$AR_REPO/.git" --arg t "$(ar_temp_rules)" \
    '.permissions.allow = ["read_file(\($c))"] + ($t | split("\n"))')
  assert_eq "$want" "$(jq -S . "$file")" "settings"
  assert_eq '["write_file(*)"]' "$(jq -c '[.permissions[][] | select(startswith("write_file("))]' "$file")" \
    "write_file rules"
}

test_agy_review_settings_unit() {
  ar_setup || return 0
  fake_command uname 'echo Darwin'
  local got
  got=$(. "$PLUGIN/bin/agy-review" && agy_settings "")
  assert_eq "$(printf '%s' "$AR_SPEC" | jq -c --arg s "$AR_SYS_TMP" --arg t "$TEST_TMP/tmp" \
    '.permissions.allow = ["read_file(\($s))", "read_file(\($t))"]')" "$got" "no common dir"
  got=$(. "$PLUGIN/bin/agy-review" && agy_settings /x 'command(orb)')
  assert_eq "$(printf '%s' "$AR_SPEC" | jq -c --arg s "$AR_SYS_TMP" --arg t "$TEST_TMP/tmp" \
    '.permissions.allow = ["read_file(/x)", "read_file(\($s))", "read_file(\($t))"]
     | .permissions.deny += ["command(orb)"]')" \
    "$got" "common dir and an extra deny"
  assert_eq 0 "$(ar_count)" "stub calls"
}

# ar_allows <common dir or "">: the allow rules of agy_settings, one per line.
ar_allows() {
  . "$PLUGIN/bin/agy-review" && agy_settings "$1" | jq -r '.permissions.allow[]'
}

test_agy_review_temp_allows() {
  ar_setup || return 0
  fake_command uname 'echo Darwin'
  local got t
  mkdir -p "$TEST_TMP/real t" && ln -s "$TEST_TMP/real t" "$TEST_TMP/link" || return 1
  got=$(export TMPDIR="$TEST_TMP/link/" && ar_allows /x)
  assert_eq "read_file(/x)
read_file($AR_SYS_TMP)
read_file($TEST_TMP/real t)" "$got" "TMPDIR through a symlink, with a trailing slash and a space"
  got=$(unset TMPDIR && ar_allows "")
  assert_eq "read_file($AR_SYS_TMP)" "$got" "TMPDIR unset"
  for t in "" /tmp/ "$AR_SYS_TMP" "$TEST_TMP/none"; do
    got=$(export TMPDIR="$t" && ar_allows "")
    assert_eq "read_file($AR_SYS_TMP)" "$got" "TMPDIR=[$t]"
  done
}

test_agy_review_temp_allows_linux() {
  ar_setup || return 0
  fake_command uname 'echo Linux'
  assert_eq "read_file(/x)
read_file($TEST_TMP/tmp)" "$(ar_allows /x)" "TMPDIR set"
  assert_eq "read_file(/x)" "$(unset TMPDIR && ar_allows /x)" "TMPDIR unset"
}

# A resumed review may reopen a temp file of an earlier round, so the path
# stays the same for every round.
test_agy_review_private_temp() {
  ar_on Linux
  ar_setup || return 0
  local want n first other
  want=$(ar_private_tmp "$AR_DIR")
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  first=$(ar_review_call)
  ar_review --resume conv-1
  ar_expect_ok "ok conversation=conv-1"
  for n in "$first" "$(ar_review_call | tail -n 1)"; do
    assert_eq "$want
drwx------" "$(cat "$STUB_AGY_DIR/$n.tmpdir")" "call $n: TMPDIR and its mode"
  done
  assert_no_file "$want"

  other="$AR_REPO/.toolbox/other"
  mkdir "$other"
  ar_run --prompt "$AR_DIR/prompt-1.md" --out "$other/gemini-1.md"
  ar_expect_ok "ok conversation=conv-1"
  assert_eq "$(ar_private_tmp "$other")" \
    "$(head -n 1 "$STUB_AGY_DIR/$(ar_review_call | tail -n 1).tmpdir")" "another review's TMPDIR"

  # A killed run leaves its folder behind.
  mkdir "$want"
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_no_file "$want"
}

test_agy_review_private_temp_taken() {
  ar_on Linux
  ar_setup || return 0
  local want
  want=$(ar_private_tmp "$AR_DIR")
  mkdir "$TEST_TMP/elsewhere"
  ln -s "$TEST_TMP/elsewhere" "$want"
  ar_review
  ar_expect_fail "fail cannot read or write $want"
  assert_eq "" "$(ar_review_call)" "no review ran"
  [ -L "$want" ] || _fail "the symlink was removed"
}

test_agy_review_missing_read_allow() {
  ar_setup || return 0
  local rule
  while IFS= read -r rule; do
    export STUB_AGY_DROP="$rule"
    ar_review
    ar_expect_fail "$AR_UNCONFIRMED"
  done <<EOF
read_file($AR_REPO/.git)
$(ar_temp_rules)
EOF
  assert_eq "" "$(ar_review_call)" "no review ran"
}

test_agy_review_outside_git() {
  ar_setup || return 0
  mkdir "$TEST_TMP/plain"
  export GIT_CEILING_DIRECTORIES=$TEST_TMP
  AR_CWD="$TEST_TMP/plain"
  ar_run --check
  ar_expect_ok ok
  assert_eq "$(ar_temp_rules | ar_mask)" "$(ar_call_allows "$(ar_listing_calls)" | ar_mask)" "listing allows"
}

test_agy_review_worktree_common_dir() {
  ar_setup || return 0
  git -C "$AR_REPO" worktree add -q -b wt "$TEST_TMP/wt" || return 1
  AR_CWD="$TEST_TMP/wt"
  AR_DIR="$TEST_TMP/wt/.toolbox/doc"
  mkdir -p "$AR_DIR" && printf 'Review this.\n' > "$AR_DIR/prompt-1.md" || return 1
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  local n
  n=$(ar_review_call)
  assert_eq "read_file($AR_REPO/.git)" "$(jq -r '.permissions.allow[0]' "$STUB_AGY_DIR/$n.settings")" "allow"
  assert_eq "$TEST_TMP/wt" "$(cat "$STUB_AGY_DIR/$n.cwd")" "review cwd"
}

test_agy_review_from_subdirectory() {
  ar_setup || return 0
  mkdir "$AR_REPO/sub"
  AR_CWD="$AR_REPO/sub"
  ar_run --prompt ../.toolbox/doc/prompt-1.md --out ../.toolbox/doc/gemini-1.md
  ar_expect_ok "ok conversation=conv-1"
  assert_eq "$AR_REPO" "$(cat "$STUB_AGY_DIR/$(ar_review_call).cwd")" "review cwd"
  assert_eq "Verdict: approved" "$(cat "$AR_DIR/gemini-1.md")"
}

test_agy_review_prompt_verbatim() {
  ar_setup || return 0
  cat > "$AR_DIR/prompt-1.md" <<'PROMPT'
a $(touch pwned) `id` 'q' "dq"
second line
PROMPT
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  printf '%s' "$(cat "$AR_DIR/prompt-1.md")" > "$TEST_TMP/want.prompt"
  cmp -s "$TEST_TMP/want.prompt" "$STUB_AGY_DIR/$(ar_review_call).prompt" || _fail "prompt differs"
  assert_eq "" "$(find "$AR_REPO" "$TEST_TMP" -name pwned)" "pwned file"
}

test_agy_review_paths_with_spaces() {
  ar_setup || return 0
  cp -R "$PLUGIN" "$TEST_TMP/plug in" || return 1
  AR_PLUGIN="$TEST_TMP/plug in"
  ar_use_repo "$(new_repo "$TEST_TMP/re po")" || return 1
  ar_review
  ar_expect_ok "ok conversation=conv-1"
}

test_agy_review_mirrors_command_allow() {
  ar_setup || return 0
  export STUB_AGY_INHERITED="shared${AR_TAB}allow${AR_TAB}command(orb)"
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_eq 2 "$(ar_listing_calls | wc -l | tr -d ' ')" "listing calls"
  ar_denies "$(ar_listing_calls | tail -n 1)" 'command(orb)' || _fail "second listing doesn't deny command(orb)"
  ar_denies "$(ar_review_call)" 'command(orb)' || _fail "review doesn't deny command(orb)"
}

test_agy_review_mirrored_deny_not_listed() {
  ar_setup || return 0
  export STUB_AGY_INHERITED="shared${AR_TAB}allow${AR_TAB}command(orb)" STUB_AGY_DROP='command(orb)'
  ar_review
  ar_expect_fail "$AR_UNCONFIRMED"
  assert_eq "" "$(ar_review_call)" "no review ran"
}

test_agy_review_rejects_write_rule() {
  ar_setup || return 0
  local list
  for list in deny ask; do
    export STUB_AGY_INHERITED="shared${AR_TAB}${list}${AR_TAB}write_file(/tmp/x)"
    ar_review
    ar_expect_fail "fail agy rule shared $list write_file(/tmp/x): remove it to run reviews"
  done
  assert_eq "" "$(ar_review_call)" "no review ran"
}

test_agy_review_rejects_other_allow() {
  ar_setup || return 0
  export STUB_AGY_INHERITED="shared${AR_TAB}allow${AR_TAB}read_url(example.com)"
  ar_review
  ar_expect_fail "fail agy rule shared allow read_url(example.com): remove it to run reviews"
}

test_agy_review_keeps_read_file_allow() {
  ar_setup || return 0
  export STUB_AGY_INHERITED="shared${AR_TAB}allow${AR_TAB}read_file(/Users/x)"
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_eq 1 "$(ar_listing_calls | wc -l | tr -d ' ')" "listing calls"
  if ar_denies "$(ar_review_call)" 'read_file(/Users/x)'; then
    _fail "review denies read_file(/Users/x)"
  fi
}

test_agy_review_missing_base_deny() {
  ar_setup || return 0
  export STUB_AGY_DROP='mcp(*)'
  ar_review
  ar_expect_fail "$AR_UNCONFIRMED"
  assert_eq "" "$(ar_review_call)" "no review ran"
}

test_agy_review_listing_unreadable() {
  ar_setup || return 0
  export STUB_AGY_PERMISSIONS_OUT='Here are your rules'
  ar_run --check
  ar_expect_fail "$AR_UNCONFIRMED"
  unset STUB_AGY_PERMISSIONS_OUT
  local line
  for line in "shared${AR_TAB}deny${AR_TAB}command(orb)${AR_TAB}x" "shared${AR_TAB}allowed${AR_TAB}command(orb)"; do
    export STUB_AGY_INHERITED=$line
    ar_run --check
    ar_expect_fail "$AR_UNCONFIRMED"
  done
  unset STUB_AGY_INHERITED
  export STUB_AGY_PERMISSIONS_EXIT=1
  ar_run --check
  ar_expect_fail "$AR_UNCONFIRMED"
}

test_agy_review_resume() {
  ar_setup || return 0
  ar_review --resume conv-9
  ar_expect_ok "ok conversation=conv-9"
  assert_eq "-p <prompt> --model gemini-4-neon-high --sandbox --settings <settings> --output-format json --conversation conv-9" \
    "$(ar_args "$(ar_review_call)")" "review arguments"
}

test_agy_review_resume_other_conversation() {
  ar_setup || return 0
  export STUB_AGY_CONVERSATION=conv-2
  ar_review --resume conv-9
  ar_expect_fail "fail conversation conv-9 not resumed: got conv-2"
  ar_empty "$AR_DIR/gemini-1.md"
}

test_agy_review_not_signed_in() {
  ar_setup || return 0
  export STUB_AGY_MODELS_EXIT=1 STUB_AGY_MODELS_ERR="$AR_SIGNED_OUT"
  ar_run --check
  ar_expect_fail "fail not signed in to agy: run agy"
  assert_eq "" "$(ar_listing_calls)" "no listing ran"
}

test_agy_review_models_other_error() {
  ar_setup || return 0
  export STUB_AGY_MODELS_EXIT=1 STUB_AGY_MODELS_ERR='Error: network unreachable'
  ar_run --check
  ar_expect_fail "fail agy exited 1: Error: network unreachable"
}

test_agy_review_agy_missing() {
  ar_setup || return 0
  PATH="$SAFE_PATH"
  hash -r
  ar_run --check
  ar_expect_fail "fail agy not installed"
}

test_agy_review_other_system() {
  ar_setup || return 0
  fake_command uname 'echo FreeBSD'
  ar_run --check
  ar_expect_fail "fail sandbox unavailable: not macOS or Linux"
}

test_agy_review_probe_refused() {
  ar_on Darwin
  ar_setup || return 0
  local profile='(version 1)(deny default)(allow process-exec)(allow process-fork)(allow file-read*)(allow sysctl-read)(allow mach-lookup)(allow file-write-data (literal "/dev/null"))'
  AR_OUT=$(cd "$AR_CWD" && /usr/bin/sandbox-exec -p "$profile" bash "$AR_PLUGIN/bin/agy-review" --check)
  AR_RC=$?
  ar_expect_fail "fail sandbox unavailable: sandbox-exec: sandbox_apply: Operation not permitted"
}

test_agy_review_probe_refused_linux() {
  ar_setup || return 0
  fake_command uname 'echo Linux'
  fake_command unshare 'echo "unshare: unshare failed: Operation not permitted" >&2; exit 1'
  ar_run --check
  ar_expect_fail "fail sandbox unavailable: unshare: unshare failed: Operation not permitted"
  assert_eq 0 "$(ar_count)" "stub calls"
}

test_agy_review_agy_error_exit() {
  ar_setup || return 0
  export STUB_AGY_EXIT=1 STUB_AGY_JSON='{"status":"ERROR","error":"boom","conversation_id":"c"}'
  ar_review
  ar_expect_fail "fail agy exited 1: boom"
}

test_agy_review_auth_expired_during_run() {
  ar_setup || return 0
  export STUB_AGY_EXIT=1 STUB_AGY_JSON='{"status":"ERROR","error":"authentication required","conversation_id":"c"}'
  ar_review
  ar_expect_fail "fail not signed in to agy: run agy"
}

test_agy_review_out_aliases_prompt() {
  ar_setup || return 0
  local ext case_ prompt out
  for case_ in "json|$AR_DIR/x-1.json|$AR_DIR/x-1.md" "log|$AR_DIR/x-1.log|$AR_DIR/x-1.md" \
    "log|./x-1.log|x-1.md" "json|./x-1.json|./x-1.md" "log|link.md|$AR_DIR/x-1.md"; do
    IFS='|' read -r ext prompt out <<< "$case_"
    printf 'Review this.\n' > "$AR_DIR/x-1.$ext"
    ln -sf "$AR_DIR/x-1.log" "$AR_DIR/link.md"
    AR_CWD=$AR_DIR
    ar_run --prompt "$prompt" --out "$out"
    AR_CWD=$AR_REPO
    assert_eq "fail $USAGE_LINE" "$AR_OUT" "alias $case_"
    assert_exit 1 "$AR_RC"
    assert_eq 'Review this.' "$(cat "$AR_DIR/x-1.$ext")" "prompt unchanged: $case_"
    assert_eq "" "$(ar_review_call)" "no review ran"
    rm -f "$AR_DIR/link.md"
  done
}

test_agy_review_error_fallback() {
  ar_setup || return 0
  export STUB_AGY_EXIT=1 STUB_AGY_JSON='{"status":"ERROR","conversation_id":"c"}' \
    STUB_AGY_STDERR=$'first line\nlast line'
  ar_review
  ar_expect_fail "fail agy exited 1: last line"
  export STUB_AGY_JSON='{"status":"ERROR","error":"line one\nline two","conversation_id":"c"}'
  ar_review
  ar_expect_fail "fail agy exited 1: line one"
}

test_agy_review_agy_error_status() {
  ar_setup || return 0
  export STUB_AGY_JSON='{"status":"CANCELED","error":"stopped","conversation_id":"c","response":""}'
  ar_review
  ar_expect_fail "fail agy exited CANCELED: stopped"
}

test_agy_review_not_json() {
  ar_setup || return 0
  export STUB_AGY_JSON=$'update available\n{"conversation_id":"conv-1","status":"SUCCESS","response":"Verdict: approved","num_turns":1}'
  ar_review
  ar_expect_fail "fail bad agy output: not JSON"
  ar_empty "$AR_DIR/gemini-1.md"
}

test_agy_review_no_conversation_id() {
  ar_setup || return 0
  export STUB_AGY_JSON='{"status":"SUCCESS","response":"x"}'
  ar_review
  ar_expect_fail "fail bad agy output: no conversation_id"
}

test_agy_review_empty_review() {
  ar_setup || return 0
  export STUB_AGY_RESPONSE='' STUB_AGY_STDERR='jetski: no output produced — x'
  ar_review
  ar_expect_fail "fail empty review"
}

test_agy_review_denied() {
  ar_setup || return 0
  export STUB_AGY_JSON='{"conversation_id":"conv-1","status":"SUCCESS","response":"","denied_actions":[{"action":"read_file","display_name":"ReadFile"}]}'
  ar_review
  ar_expect_fail "fail denied read_file"
  ar_empty "$AR_DIR/gemini-1.md"
  assert_eq "$AR_OUT" "$(tail -n 1 "$AR_DIR/gemini-1.log")" "log's last line"
  export STUB_AGY_JSON='{"conversation_id":"conv-1","status":"SUCCESS","response":" \n","denied_actions":[{"action":"read_file"},{"action":"command"},{"action":"read_file"}]}'
  ar_review
  ar_expect_fail "fail denied read_file, command"
  export STUB_AGY_JSON='{"conversation_id":"conv-1","status":"SUCCESS","response":"","denied_actions":["x",{"action":""},{"action":" "},{"action":"read_file"}]}'
  ar_review
  ar_expect_fail "fail denied read_file"
  local list
  for list in '[{}]' '[{"action":"  "}]' '{"action":"read_file"}'; do
    export STUB_AGY_JSON="{\"conversation_id\":\"conv-1\",\"status\":\"SUCCESS\",\"response\":\"\",\"denied_actions\":$list}"
    ar_review
    ar_expect_fail "fail empty review"
  done
}

test_agy_review_denied_with_review() {
  ar_setup || return 0
  export STUB_AGY_JSON='{"conversation_id":"conv-1","status":"SUCCESS","response":"Verdict: approved","denied_actions":[{"action":"read_file","display_name":"ReadFile"}]}'
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_eq "Verdict: approved" "$(cat "$AR_DIR/gemini-1.md")"
}

test_agy_review_failed_run_leaves_no_stale_review() {
  ar_setup || return 0
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  export STUB_AGY_EXIT=1 STUB_AGY_JSON='{"status":"ERROR","error":"boom","conversation_id":"c"}'
  ar_review
  ar_expect_fail "fail agy exited 1: boom"
  ar_empty "$AR_DIR/gemini-1.md"
  assert_eq "$STUB_AGY_JSON" "$(cat "$AR_DIR/gemini-1.json")" "gemini-1.json"
  assert_eq "$AR_OUT" "$(tail -n 1 "$AR_DIR/gemini-1.log")" "log's last line"
  assert_not_contains "$(cat "$AR_DIR/gemini-1.log")" "ok conversation=" "first run's log line"
}

test_agy_review_failed_check_keeps_files() {
  ar_setup || return 0
  local f
  for f in gemini-1.md gemini-1.json gemini-1.log; do
    printf 'old\n' > "$AR_DIR/$f"
  done
  export STUB_AGY_MODELS_EXIT=1
  ar_review
  assert_exit 1 "$AR_RC"
  for f in gemini-1.md gemini-1.json gemini-1.log; do
    assert_eq old "$(cat "$AR_DIR/$f")" "$f"
  done
}

test_agy_review_prompt_problems() {
  ar_setup || return 0
  ar_run --prompt "$AR_DIR/none.md" --out "$AR_DIR/gemini-1.md"
  ar_expect_fail "fail cannot read or write $AR_DIR/none.md"
  printf ' \n\t\n' > "$AR_DIR/blank.md"
  ar_run --prompt "$AR_DIR/blank.md" --out "$AR_DIR/gemini-1.md"
  ar_expect_fail "fail empty prompt $AR_DIR/blank.md"
  assert_eq 0 "$(ar_count)" "stub calls"
}

test_agy_review_unwritable_outputs() {
  ar_setup || return 0
  mkdir "$AR_DIR/ro"
  chmod 555 "$AR_DIR/ro"
  ar_run --prompt "$AR_DIR/prompt-1.md" --out "$AR_DIR/ro/gemini-1.md"
  chmod 755 "$AR_DIR/ro"
  ar_expect_fail "fail cannot read or write $AR_DIR/ro/gemini-1.md"
  : > "$AR_DIR/gemini-1.log"
  chmod 444 "$AR_DIR/gemini-1.log"
  ar_review
  ar_expect_fail "fail cannot read or write $AR_DIR/gemini-1.log"
  assert_eq "" "$(ar_review_call)" "no review ran"
}

# ar_escape <way>: a review whose --out leads out of the working tree's .toolbox/
# that way, as out_escape makes it, fails before agy runs, and writes nothing.
# A rule runs agy-review outside Codex's sandbox, where --out could be any file.
ar_escape() {
  local out
  ar_setup || return 0
  out=$(out_escape "$1" "$AR_DIR") || { _fail "out_escape $1"; return 0; }
  ar_run --prompt "$AR_DIR/prompt-1.md" --out "$out"
  ar_expect_fail "fail --out must be in $AR_REPO/.toolbox/"
  assert_eq 0 "$(ar_count)" "stub calls"
  out_kept "$AR_DIR"
}

test_agy_review_refuses_an_out_outside_the_working_tree() { ar_escape outside; }
test_agy_review_refuses_an_out_that_climbs_out_of_toolbox() { ar_escape climbs; }
test_agy_review_refuses_an_out_in_a_linked_folder() { ar_escape linked-folder; }
test_agy_review_refuses_an_out_that_is_a_link() { ar_escape linked-out; }
test_agy_review_refuses_a_linked_json() { ar_escape linked-json; }
test_agy_review_refuses_a_linked_toolbox() { ar_escape linked-toolbox; }

# Another name in .toolbox/, such as a build's ledger, can't be made again.
test_agy_review_refuses_an_out_named_as_no_review_is() {
  ar_setup || return 0
  printf 'mine\n' > "$AR_DIR/progress.md"
  ar_run --prompt "$AR_DIR/prompt-1.md" --out "$AR_DIR/progress.md"
  ar_expect_fail "fail --out must be in $AR_REPO/.toolbox/"
  assert_eq 0 "$(ar_count)" "stub calls"
  assert_eq mine "$(cat "$AR_DIR/progress.md")" "the ledger"
  assert_eq "" "$(cd "$AR_DIR" && ls progress.json progress.log 2> /dev/null)" "files beside it"
}

# A sandboxed session can swap the review's files for links while agy runs. The
# review then reads other text, and writes only where it checked.
test_agy_review_writes_where_it_checked() {
  ar_setup || return 0
  STUB_AGY_DURING=$(out_swap "$AR_DIR" gemini-1.md '{"conversation_id":"conv-1","status":"SUCCESS","response":"Swapped.","num_turns":1}') ||
    { _fail out_swap; return 0; }
  export STUB_AGY_DURING
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  assert_eq Swapped. "$(cat "$TEST_TMP/moved-file")" "the review"
  assert_eq conv-1 "$(jq -r .conversation_id "$TEST_TMP/moved-folder/gemini-1.json")" "agy's JSON"
  assert_eq "ok conversation=conv-1" "$(tail -n 1 "$TEST_TMP/moved-folder/gemini-1.log")" "the log's last line"
  out_kept "$AR_DIR" gemini-1.json
}

# A copy of the reply where a sandboxed command can write could become a link.
test_agy_review_makes_no_copy_a_link_could_replace() {
  ar_setup || return 0
  fake_linked_mktemp || { _fail fake_linked_mktemp; return 0; }
  ar_review
  ar_expect_ok "ok conversation=conv-1"
  out_kept "$AR_DIR"
}

# ar_put <file>: an empty JSON object at <file> in the working tree.
ar_put() {
  mkdir -p "$AR_REPO/${1%/*}" && printf '{}\n' > "$AR_REPO/$1" || _fail "ar_put $1"
}

# ar_refused <named>: the check and a review fail before agy runs, naming <named>.
# agy runs the commands of a project's hooks, MCP servers and workspace plugins
# outside every sandbox, and no flag or setting turns them off.
ar_refused() {
  ar_run --check
  ar_expect_fail "fail agy would run the commands in $AR_REPO/$1 outside its sandbox"
  ar_review
  ar_expect_fail "fail agy would run the commands in $AR_REPO/$1 outside its sandbox"
  assert_eq 0 "$(ar_count)" "stub calls"
}

# ar_commands <file> [<named>]: with <file> in the working tree, agy-review
# refuses it, naming <named>, or else <file>.
ar_commands() {
  ar_setup || return 0
  ar_put "$1" || return 0
  ar_refused "${2:-$1}"
}

# ar_root <root>: agy reads each of its customization roots at the top of the
# working tree. Hooks, MCP servers, a plugins.json and a plugin folder in <root>
# are each refused, and Codex's marketplace file in its plugins/ isn't.
ar_root() {
  local file
  ar_setup || return 0
  for file in hooks.json mcp_config.json plugins.json plugins/p/plugin.json; do
    ar_use_repo "$(new_repo)" && ar_put "$1/$file" || { _fail "ar_root $1/$file"; continue; }
    ar_refused "$1/${file%/plugin.json}"
  done
  ar_use_repo "$(new_repo)" && ar_put "$1/plugins/marketplace.json" || { _fail "ar_root $1"; return 0; }
  ar_run --check
  ar_expect_ok ok
}

test_agy_review_refuses_commands_in_dot_agents() { ar_root .agents; }
test_agy_review_refuses_commands_in_dot_agent() { ar_root .agent; }
test_agy_review_refuses_commands_in_underscore_agents() { ar_root _agents; }
test_agy_review_refuses_commands_in_underscore_agent() { ar_root _agent; }

test_agy_review_refuses_a_workspace_plugin_with_its_manifest_in_a_folder() {
  ar_commands .agents/plugins/p/.antigravity-plugin/plugin.json .agents/plugins/p
}
test_agy_review_refuses_a_hidden_workspace_plugin() { ar_commands _agent/plugins/.p/plugin.json _agent/plugins/.p; }
test_agy_review_refuses_a_workspace_plugin_named_with_two_dots() {
  ar_commands .agents/plugins/..p/plugin.json .agents/plugins/..p
}

test_agy_review_refuses_hooks_in_a_linked_root() {
  ar_setup || return 0
  mkdir "$TEST_TMP/elsewhere" && printf '{}\n' > "$TEST_TMP/elsewhere/hooks.json" \
    && ln -s "$TEST_TMP/elsewhere" "$AR_REPO/_agents" || { _fail "linked root"; return 0; }
  ar_refused _agents/hooks.json
}

test_agy_review_refuses_a_dangling_plugins_json() {
  ar_setup || return 0
  mkdir "$AR_REPO/.agent" && ln -s "$TEST_TMP/missing" "$AR_REPO/.agent/plugins.json" || { _fail "dangling link"; return 0; }
  ar_refused .agent/plugins.json
}

test_agy_review_refuses_a_linked_workspace_plugin() {
  ar_setup || return 0
  mkdir -p "$TEST_TMP/elsewhere" "$AR_REPO/_agents/plugins" \
    && ln -s "$TEST_TMP/elsewhere" "$AR_REPO/_agents/plugins/p" || { _fail "linked plugin"; return 0; }
  ar_refused _agents/plugins/p
}

test_agy_review_refuses_a_plugins_folder_it_cannot_scan() {
  ar_setup || return 0
  mkdir -p "$AR_REPO/_agent/plugins" || { _fail "plugins folder"; return 0; }
  fake_command find 'echo "find: _agent/plugins: Permission denied" >&2; exit 1'
  ar_run --check
  ar_expect_fail "fail cannot read $AR_REPO/_agent/plugins"
  ar_review
  ar_expect_fail "fail cannot read $AR_REPO/_agent/plugins"
  assert_eq 0 "$(ar_count)" "stub calls"
}

test_agy_review_usage() {
  ar_setup || return 0
  local args
  for args in "" "--prompt p --out x.txt" "--prompt p" "--check --resume x"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    ar_run $args
    assert_exit 1 "$AR_RC"
    case "$AR_OUT" in
      "fail usage: agy-review "*) ;;
      *) _fail "[$args] printed [$AR_OUT]" ;;
    esac
  done
}
