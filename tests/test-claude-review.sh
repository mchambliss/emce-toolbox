# Tests for `bin/claude-review`, and for the `bin/review-check` of Antigravity and
# Codex. Sourced by tests/emce-toolbox.test.sh.

CR_SIGNED_OUT='fail not signed in to claude with a subscription: run claude auth login'

# cr_setup: the fake claude first on PATH, recording into $STUB_CLAUDE_DIR, and a
# repository with a review folder, CR_DIR.
# Linux's sandbox commands are faked. On macOS, the script probes the real one.
cr_setup() {
  PATH="$TEST_TMP/stubbin:$SAFE_PATH"
  hash -r
  export STUB_CLAUDE_DIR="$TEST_TMP/claude"
  mkdir "$TEST_TMP/stubbin" && ln -s "$STUB_DIR/claude" "$TEST_TMP/stubbin/claude" &&
    CR_REPO=$(new_repo) && CR_DIR="$CR_REPO/.toolbox/doc" && mkdir -p "$CR_DIR" &&
    printf 'Review this.\n' > "$CR_DIR/prompt-1.md" || { _fail "cr_setup"; return 1; }
  CR_CWD=$CR_REPO
  fake_command bwrap :
  fake_command socat :
}

# cr_worktree: adds a worktree of CR_REPO, CR_TREE, to review from.
cr_worktree() {
  CR_TREE="$TEST_TMP/wt"
  CR_CWD=$CR_TREE
  git -C "$CR_REPO" worktree add -q -b wt "$CR_TREE"
}

# cr_run <args>: runs claude-review from $CR_CWD; sets CR_OUT and CR_RC, and
# asserts that stdout is one line.
cr_run() {
  CR_OUT=$(cd "$CR_CWD" && bash "$ANTIGRAVITY/bin/claude-review" "$@")
  CR_RC=$?
  assert_eq 1 "$(printf '%s\n' "$CR_OUT" | wc -l | tr -d ' ')" "stdout lines"
}

# cr_review [args]: a run of prompt-1.md into claude-1.md in $CR_DIR.
cr_review() {
  cr_run --prompt "$CR_DIR/prompt-1.md" --out "$CR_DIR/claude-1.md" "$@"
}

# cr_wait <test expression>: waits until it holds, for up to 20 seconds.
cr_wait() {
  local tries=0
  until test "$@" || [ "$tries" -ge 200 ]; do
    sleep 0.1
    tries=$((tries + 1))
  done
}

# cr_start <working tree>: starts a review there in the background, CR_PID, and
# returns once its claude runs, which goes on until <working tree>.go appears.
# The review prints to <working tree>.out.
cr_start() {
  (
    cd "$1" && STUB_CLAUDE_DIR="$1.claude" STUB_CLAUDE_UNTIL="$1.go" STUB_CLAUDE_LEAVES="$1"$'\n'"$CR_REPO" \
      bash "$ANTIGRAVITY/bin/claude-review" --prompt "$CR_DIR/prompt-1.md" --out "$1.md"
  ) > "$1.out" 2>&1 &
  CR_PID=$!
  cr_wait -e "$1/.claude/.cc-writes"
}

cr_expect_ok() {
  assert_eq "$1" "$CR_OUT"
  assert_exit 0 "$CR_RC"
}

cr_expect_fail() {
  assert_eq "$1" "$CR_OUT"
  assert_exit 1 "$CR_RC"
}

# cr_recorded <what>: what the fake claude recorded of its last call.
cr_recorded() {
  cat "$STUB_CLAUDE_DIR/$(cat "$STUB_CLAUDE_DIR/count").$1"
}

# cr_no_review: fails if any call was a review.
cr_no_review() {
  assert_eq "" "$(find "$STUB_CLAUDE_DIR" -name '*.prompt' 2> /dev/null)" "reviews that ran"
}

# cr_settings <denyWrite JSON array> <allowRead JSON array>: the settings a review
# must get, with their keys and those arrays sorted.
cr_settings() {
  jq -S . << EOF
{
  "autoMemoryEnabled": false,
  "permissions": {"allow": ["Bash"], "ask": ["Bash"]},
  "sandbox": {
    "enabled": true, "failIfUnavailable": true,
    "autoAllowBashIfSandboxed": true, "allowUnsandboxedCommands": false,
    "filesystem": {"denyWrite": $1, "denyRead": ["~"], "allowRead": $2},
    "network": {"allowedDomains": []}
  },
  "env": {"GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
}
EOF
}

# cr_got_settings: the settings the last call got, sorted the same way.
cr_got_settings() {
  cr_recorded settings | jq -S '.sandbox.filesystem |= map_values(unique)'
}

CR_ARGS='-p --model opus --effort xhigh --safe-mode --restricted --strict-mcp-config --permission-mode dontAsk --permission-prompts none --tools Read,Glob,Grep,Bash --output-format json --settings <settings>'

test_claude_review_check_ok() {
  cr_setup || return 0
  cr_run --check
  cr_expect_ok ok
  assert_eq "auth status" "$(cr_recorded args | paste -sd ' ' -)" "the call"
  cr_no_review
}

test_claude_review_runs_claude() {
  cr_setup || return 0
  mkdir "$CR_REPO/sub"
  CR_CWD="$CR_REPO/sub"
  printf 'a $(touch pwned) `id` "dq"\n-second line\n' > "$CR_DIR/prompt-1.md"
  export ANTHROPIC_API_KEY=key
  cr_run --prompt ../.toolbox/doc/prompt-1.md --out ../.toolbox/doc/claude-1.md
  cr_expect_ok "ok conversation=conv-1"
  assert_eq "$CR_ARGS" "$(cr_recorded args | paste -sd ' ' -)" "review arguments"
  assert_eq "$(cr_settings "[\"$CR_REPO\", \"$CR_REPO/.git\"]" "[\"$CR_REPO\", \"$CR_REPO/.git\"]")" \
    "$(cr_got_settings)" "settings"
  assert_eq "$CR_REPO" "$(cr_recorded cwd)" "review cwd"
  cmp -s "$CR_DIR/prompt-1.md" "$STUB_CLAUDE_DIR/2.prompt" || _fail "prompt differs"
  assert_eq $'unset\nunset' "$(cat "$STUB_CLAUDE_DIR"/*.key)" "the API key"
  assert_eq "Verdict: approved" "$(cat "$CR_DIR/claude-1.md")" "the review"
  jq -e .session_id "$CR_DIR/claude-1.json" > /dev/null || _fail "claude-1.json doesn't parse"
  assert_eq "$CR_OUT" "$(tail -n 1 "$CR_DIR/claude-1.log")" "log's last line"
}

test_claude_review_from_a_worktree() {
  cr_setup && cr_worktree || return 0
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_eq "$CR_ARGS --add-dir $CR_REPO/.git" "$(cr_recorded args | paste -sd ' ' -)" "review arguments"
  assert_eq "$(cr_settings "[\"$CR_REPO/.git\", \"$CR_REPO/.git/worktrees/wt\", \"$CR_TREE\"]" "[\"$CR_REPO/.git\", \"$CR_TREE\"]")" \
    "$(cr_got_settings)" "settings"
  assert_eq "$CR_TREE" "$(cr_recorded cwd)" "review cwd"
}

test_claude_review_outside_git() {
  cr_setup || return 0
  CR_CWD="$TEST_TMP/plain"
  mkdir "$CR_CWD"
  export GIT_CEILING_DIRECTORIES=$TEST_TMP
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_eq "$CR_ARGS" "$(cr_recorded args | paste -sd ' ' -)" "review arguments"
  assert_eq "$(cr_settings "[\"$CR_CWD\"]" "[\"$CR_CWD\"]")" "$(cr_got_settings)" "settings"
}

# Claude Code's sandbox reads these as wildcards, which could let it read more.
test_claude_review_refuses_a_wildcard_in_a_path() {
  cr_setup || return 0
  local name
  for name in 'a*b' 'a?b' 'a[b]'; do
    CR_CWD="$TEST_TMP/$name"
    git -C "$CR_REPO" worktree add -q --detach "$CR_CWD" || return 1
    cr_review
    cr_expect_fail "fail sandbox unavailable: a wildcard in $CR_CWD"
  done
  cr_no_review
}

test_claude_review_resume() {
  cr_setup || return 0
  cr_review --resume conv-9
  cr_expect_ok "ok conversation=conv-9"
  assert_eq "$CR_ARGS --resume=conv-9" "$(cr_recorded args | paste -sd ' ' -)" "review arguments"
}

test_claude_review_resume_other_conversation() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"is_error":false,"session_id":"conv-2","result":"Verdict: approved"}'
  cr_review --resume conv-9
  cr_expect_fail "fail conversation conv-9 not resumed: got conv-2"
  assert_eq "" "$(cat "$CR_DIR/claude-1.md")" "the review"
}

test_claude_review_not_signed_in() {
  cr_setup || return 0
  local auth
  export STUB_CLAUDE_AUTH_EXIT=1
  for auth in '{"loggedIn": false, "authMethod": "none"}' 'Not logged in' ''; do
    export STUB_CLAUDE_AUTH="$auth"
    cr_review
    cr_expect_fail "$CR_SIGNED_OUT"
  done
  export STUB_CLAUDE_AUTH='{"loggedIn": true, "authMethod": "api_key"}' STUB_CLAUDE_AUTH_EXIT=0
  cr_review
  cr_expect_fail "$CR_SIGNED_OUT"
  cr_no_review
}

test_claude_review_tool_missing() {
  cr_setup || return 0
  local path=$PATH
  PATH=$(path_without claude)
  cr_run --check
  cr_expect_fail "fail claude not installed"
  PATH=$path
  PATH=$(path_without jq)
  cr_run --check
  cr_expect_fail "fail jq not installed"
}

test_claude_review_sandbox_unavailable() {
  cr_setup || return 0
  local path
  fake_command uname 'echo Linux'
  path=$PATH
  PATH=$(path_without socat)
  cr_run --check
  cr_expect_fail "fail sandbox unavailable: no socat"
  PATH=$path
  fake_command bwrap 'echo "bwrap: setting up uid map: Permission denied" >&2; exit 1'
  cr_run --check
  cr_expect_fail "fail sandbox unavailable: bwrap: setting up uid map: Permission denied"
  cr_review
  cr_expect_fail "fail sandbox unavailable: bwrap: setting up uid map: Permission denied"
  cr_no_review
}

test_claude_review_claude_error_exit() {
  cr_setup || return 0
  export STUB_CLAUDE_EXIT=1 STUB_CLAUDE_STDERR=$'first line\nlast line' STUB_CLAUDE_JSON=''
  cr_review
  cr_expect_fail "fail claude exited 1: last line"
  export STUB_CLAUDE_JSON='{"is_error":true,"session_id":"c","result":"boom\nmore"}'
  cr_review
  cr_expect_fail "fail claude exited 1: boom"
  export STUB_CLAUDE_JSON='{"is_error":true,"session_id":"c","errors":["no such conversation"]}'
  cr_review
  cr_expect_fail "fail claude exited 1: no such conversation"
  assert_eq "" "$(cat "$CR_DIR/claude-1.md")" "the review"
}

test_claude_review_claude_error_result() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"is_error":true,"session_id":"c","result":"overloaded"}'
  cr_review
  cr_expect_fail "fail claude reported an error: overloaded"
}

test_claude_review_not_json() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='Verdict: approved'
  cr_review
  cr_expect_fail "fail bad claude output: not JSON"
}

test_claude_review_no_session_id() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"is_error":false,"result":"Verdict: approved"}'
  cr_review
  cr_expect_fail "fail bad claude output: no session_id"
}

test_claude_review_empty_review() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"is_error":false,"session_id":"c","result":" \n"}'
  cr_review
  cr_expect_fail "fail empty review"
  export STUB_CLAUDE_JSON='{"is_error":false,"session_id":"c","result":"","permission_denials":[{"tool_name":"Bash"},{"tool_name":"Read"},{"tool_name":"Bash"}]}'
  cr_review
  cr_expect_fail "fail denied Bash, Read"
}

test_claude_review_removes_what_claude_leaves() {
  cr_setup && cr_worktree || return 0
  local code
  for code in 0 1; do
    export STUB_CLAUDE_EXIT=$code STUB_CLAUDE_LEAVES="$CR_TREE"$'\n'"$CR_REPO"
    cr_review
    assert_exit "$code" "$CR_RC"
    assert_no_file "$CR_TREE/.claude"
    assert_no_file "$CR_REPO/.claude"
  done
}

test_claude_review_keeps_what_was_there() {
  cr_setup && cr_worktree || return 0
  mkdir -p "$CR_TREE/.claude" "$CR_REPO/.claude/.cc-writes"
  : > "$CR_TREE/.claude/settings.json"
  : > "$CR_REPO/.claude/.cc-writes/file"
  export STUB_CLAUDE_LEAVES="$CR_TREE"$'\n'"$CR_REPO"
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_file "$CR_TREE/.claude/settings.json"
  assert_no_file "$CR_TREE/.claude/.cc-writes"
  assert_file "$CR_REPO/.claude/.cc-writes/file"
}

# A .claude/ that something else puts a file in during the review stays.
test_claude_review_keeps_a_folder_in_use() {
  cr_setup || return 0
  export STUB_CLAUDE_LEAVES="$CR_REPO"$'\n'"$CR_REPO/.claude/other"
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_no_file "$CR_REPO/.claude/.cc-writes"
  assert_file "$CR_REPO/.claude/other"
}

# The second starts while the first's folders are in the main checkout, and makes
# them there again once the first has ended.
test_claude_review_two_at_once() {
  cr_setup && cr_worktree || return 0
  local other="$TEST_TMP/wt2" first second
  git -C "$CR_REPO" worktree add -q -b wt2 "$other"
  cr_start "$CR_TREE"
  first=$CR_PID
  cr_start "$other"
  second=$CR_PID
  : > "$CR_TREE.go"
  wait "$first"
  assert_exit 0 "$?"
  : > "$other.go"
  wait "$second"
  assert_exit 0 "$?"
  assert_eq "ok conversation=conv-1" "$(cat "$CR_TREE.out")" "the first review"
  assert_eq "ok conversation=conv-1" "$(cat "$other.out")" "the second review"
  assert_no_file "$CR_TREE/.claude"
  assert_no_file "$other/.claude"
  assert_no_file "$CR_REPO/.claude"
}

test_claude_review_interrupted() {
  cr_setup && cr_worktree || return 0
  export STUB_CLAUDE_HANG="$TEST_TMP/hanging" STUB_CLAUDE_LEAVES="$CR_TREE"$'\n'"$CR_REPO"
  local signal pid
  for signal in INT TERM HUP; do
    rm -f "$STUB_CLAUDE_HANG"
    # A job in the background starts with INT ignored, so Perl restores it.
    (
      cd "$CR_CWD" && exec perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV' \
        bash "$ANTIGRAVITY/bin/claude-review" --prompt "$CR_DIR/prompt-1.md" --out "$CR_DIR/claude-1.md"
    ) > /dev/null 2>&1 &
    pid=$!
    cr_wait -s "$STUB_CLAUDE_HANG"
    assert_file "$STUB_CLAUDE_HANG"
    kill -s "$signal" "$pid"
    wait "$pid"
    [ "$?" -ne 0 ] || _fail "$signal: exited 0"
    assert_no_file "$CR_TREE/.claude"
    assert_no_file "$CR_REPO/.claude"
    if kill "$(cat "$STUB_CLAUDE_HANG")" 2> /dev/null; then
      _fail "$signal: claude still ran"
    fi
  done
}

test_claude_review_usage() {
  cr_setup || return 0
  cr_run
  cr_expect_fail "fail usage: claude-review --check | --prompt <file> --out <file>.md [--resume <conversation>]"
}

test_antigravity_review_check() {
  cr_setup || return 0
  local args
  assert_eq ok "$(bash "$ANTIGRAVITY/bin/review-check" claude)" "signed in"
  export STUB_CLAUDE_AUTH='{"loggedIn": false}' STUB_CLAUDE_AUTH_EXIT=1
  assert_eq "$CR_SIGNED_OUT" "$(bash "$ANTIGRAVITY/bin/review-check" claude)" "signed out"
  bash "$ANTIGRAVITY/bin/review-check" claude > /dev/null
  assert_exit 1 "$?"
  for args in "" agy "claude extra" "codex extra"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    assert_eq 'fail usage: review-check claude|codex' "$(bash "$ANTIGRAVITY/bin/review-check" $args)" "[$args]"
  done
  bash "$ANTIGRAVITY/bin/review-check" > /dev/null
  assert_exit 1 "$?"
}

# Signed out of claude, which a Codex review doesn't need.
test_antigravity_review_check_codex() {
  cr_setup || return 0
  export STUB_CODEX_DIR="$TEST_TMP/codex" STUB_CLAUDE_AUTH='{"loggedIn": false}' STUB_CLAUDE_AUTH_EXIT=1
  CR_OUT=$(bash "$ANTIGRAVITY/bin/review-check" codex)
  CR_RC=$?
  cr_expect_fail 'fail codex not installed'
  ln -s "$STUB_DIR/codex" "$TEST_TMP/stubbin/codex"
  CR_OUT=$(bash "$ANTIGRAVITY/bin/review-check" codex)
  CR_RC=$?
  cr_expect_ok ok
  export STUB_CODEX_LOGIN_EXIT=1
  CR_OUT=$(bash "$ANTIGRAVITY/bin/review-check" codex)
  CR_RC=$?
  cr_expect_fail 'fail not signed in to codex: run codex login'
}

# Codex's own reviewer is GPT, so its outside reviewer is only Claude.
test_codex_review_check() {
  cr_setup || return 0
  local args
  export STUB_CODEX_DIR="$TEST_TMP/codex"
  ln -s "$STUB_DIR/codex" "$TEST_TMP/stubbin/codex" || return 1
  CR_OUT=$(bash "$CODEX/bin/review-check" claude)
  CR_RC=$?
  cr_expect_ok ok
  export STUB_CLAUDE_AUTH='{"loggedIn": false}' STUB_CLAUDE_AUTH_EXIT=1
  CR_OUT=$(bash "$CODEX/bin/review-check" claude)
  CR_RC=$?
  cr_expect_fail "$CR_SIGNED_OUT"
  for args in "" codex agy "claude extra"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    CR_OUT=$(bash "$CODEX/bin/review-check" $args)
    CR_RC=$?
    cr_expect_fail 'fail usage: review-check claude'
  done
  assert_no_file "$STUB_CODEX_DIR"
}
