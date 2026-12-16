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

# cr_worktree: adds a worktree of CR_REPO, CR_TREE, to review from, with its own
# review folder, CR_DIR.
cr_worktree() {
  CR_TREE="$TEST_TMP/wt"
  CR_CWD=$CR_TREE
  CR_DIR="$CR_TREE/.toolbox/doc"
  git -C "$CR_REPO" worktree add -q -b wt "$CR_TREE" && mkdir -p "$CR_DIR" &&
    printf 'Review this.\n' > "$CR_DIR/prompt-1.md"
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
  mkdir -p "$1/.toolbox" || return 1
  (
    cd "$1" && STUB_CLAUDE_DIR="$1.claude" STUB_CLAUDE_UNTIL="$1.go" STUB_CLAUDE_LEAVES="$1"$'\n'"$CR_REPO" \
      bash "$ANTIGRAVITY/bin/claude-review" --prompt "$CR_DIR/prompt-1.md" --out "$1/.toolbox/claude-1.md"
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
  "env": {
    "CLAUDE_CODE_DISABLE_BACKGROUND_TASKS": "1",
    "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"
  }
}
EOF
}

# cr_got_settings: the settings the last call got, sorted the same way.
cr_got_settings() {
  cr_recorded settings | jq -S '.sandbox.filesystem |= map_values(unique)'
}

CR_ARGS='-p --model opus --effort xhigh --safe-mode --restricted --strict-mcp-config --permission-mode dontAsk --permission-prompts none --tools Read,Glob,Grep,Bash --output-format json --verbose --settings <settings>'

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
  jq -e 'last.session_id' "$CR_DIR/claude-1.json" > /dev/null || _fail "claude-1.json doesn't parse"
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

# Outside git, the review's folder is its working tree's top.
test_claude_review_outside_git() {
  cr_setup || return 0
  CR_CWD="$TEST_TMP/plain"
  mkdir "$CR_CWD"
  export GIT_CEILING_DIRECTORIES=$TEST_TMP
  cr_review
  cr_expect_fail "fail --out must be in $CR_CWD/.toolbox/"
  cr_no_review
  CR_DIR="$CR_CWD/.toolbox/doc"
  mkdir -p "$CR_DIR" && printf 'Review this.\n' > "$CR_DIR/prompt-1.md" || return 1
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
    CR_DIR="$CR_CWD/.toolbox/doc"
    git -C "$CR_REPO" worktree add -q --detach "$CR_CWD" && mkdir -p "$CR_DIR" &&
      printf 'Review this.\n' > "$CR_DIR/prompt-1.md" || return 1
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
  export STUB_CLAUDE_JSON='{"type":"result","is_error":false,"session_id":"conv-2","result":"Verdict: approved"}'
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
  export STUB_CLAUDE_JSON='{"type":"result","is_error":true,"session_id":"c","result":"boom\nmore"}'
  cr_review
  cr_expect_fail "fail claude exited 1: boom"
  export STUB_CLAUDE_JSON='{"type":"result","is_error":true,"session_id":"c","errors":["no such conversation"]}'
  cr_review
  cr_expect_fail "fail claude exited 1: no such conversation"
  assert_eq "" "$(cat "$CR_DIR/claude-1.md")" "the review"
}

test_claude_review_claude_error_result() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"type":"result","is_error":true,"session_id":"c","result":"overloaded"}'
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
  export STUB_CLAUDE_JSON='{"type":"result","is_error":false,"result":"Verdict: approved"}'
  cr_review
  cr_expect_fail "fail bad claude output: no session_id"
}

test_claude_review_empty_review() {
  cr_setup || return 0
  export STUB_CLAUDE_JSON='{"type":"result","is_error":false,"session_id":"c","result":" \n"}'
  cr_review
  cr_expect_fail "fail empty review"
  export STUB_CLAUDE_JSON='{"type":"result","is_error":false,"session_id":"c","result":"","permission_denials":[{"tool_name":"Bash"},{"tool_name":"Read"},{"tool_name":"Bash"}]}'
  cr_review
  cr_expect_fail "fail denied Bash, Read"
}

# A background command that ends after the review starts another turn, and claude's
# plain JSON holds only the last turn's reply.
test_claude_review_keeps_a_review_that_another_turn_follows() {
  cr_setup || return 0
  export STUB_CLAUDE_TURNS='{"type":"result","is_error":false,"session_id":"conv-1","result":"1. must-fix: a.sh:3\n\nVerdict: changes requested"}
{"type":"result","is_error":false,"session_id":"conv-1","result":"The review above stands."}'
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_eq $'1. must-fix: a.sh:3\n\nVerdict: changes requested\n\nThe review above stands.' \
    "$(cat "$CR_DIR/claude-1.md")" "the review"
}

test_claude_review_names_the_error_of_a_later_turn() {
  cr_setup || return 0
  export STUB_CLAUDE_TURNS='{"type":"result","is_error":false,"session_id":"conv-1","result":"Verdict: approved"}
{"type":"result","is_error":true,"session_id":"conv-1","result":"overloaded"}'
  cr_review
  cr_expect_fail "fail claude reported an error: overloaded"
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
    # A job in the background starts with INT ignored, and the runner may ignore TERM or HUP.
    (
      cd "$CR_CWD" && exec perl -e '$SIG{$_} = "DEFAULT" for qw(INT TERM HUP); exec @ARGV' \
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

# cr_escape <way>: a review whose --out leads out of the working tree's .toolbox/
# that way, as out_escape makes it, fails before claude runs, and writes nothing.
# A rule runs claude-review outside Codex's sandbox, where --out could be any file.
cr_escape() {
  local out
  cr_setup || return 0
  out=$(out_escape "$1" "$CR_DIR") || { _fail "out_escape $1"; return 0; }
  cr_run --prompt "$CR_DIR/prompt-1.md" --out "$out"
  cr_expect_fail "fail --out must be in $CR_REPO/.toolbox/"
  assert_no_file "$STUB_CLAUDE_DIR"
  out_kept "$CR_DIR"
}

test_claude_review_refuses_an_out_outside_the_working_tree() { cr_escape outside; }
test_claude_review_refuses_an_out_that_climbs_out_of_toolbox() { cr_escape climbs; }
test_claude_review_refuses_an_out_in_a_linked_folder() { cr_escape linked-folder; }
test_claude_review_refuses_an_out_that_is_a_link() { cr_escape linked-out; }
test_claude_review_refuses_a_linked_json() { cr_escape linked-json; }
test_claude_review_refuses_a_linked_toolbox() { cr_escape linked-toolbox; }

# Another name in .toolbox/, such as a build's ledger, can't be made again.
test_claude_review_refuses_an_out_named_as_no_review_is() {
  cr_setup || return 0
  printf 'mine\n' > "$CR_DIR/progress.md"
  cr_run --prompt "$CR_DIR/prompt-1.md" --out "$CR_DIR/progress.md"
  cr_expect_fail "fail --out must be in $CR_REPO/.toolbox/"
  assert_no_file "$STUB_CLAUDE_DIR"
  assert_eq mine "$(cat "$CR_DIR/progress.md")" "the ledger"
  assert_eq "" "$(cd "$CR_DIR" && ls progress.json progress.log 2> /dev/null)" "files beside it"
}

# A sandboxed session can swap the review's files for links while claude runs. The
# review then reads other text, and writes only where it checked.
test_claude_review_writes_where_it_checked() {
  cr_setup || return 0
  STUB_CLAUDE_DURING=$(out_swap "$CR_DIR" claude-1.md '{"type":"result","is_error":false,"session_id":"conv-1","result":"Swapped."}') ||
    { _fail out_swap; return 0; }
  export STUB_CLAUDE_DURING
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  assert_eq Swapped. "$(cat "$TEST_TMP/moved-file")" "the review"
  assert_eq conv-1 "$(jq -r 'last.session_id' "$TEST_TMP/moved-folder/claude-1.json")" "claude's JSON"
  assert_eq "ok conversation=conv-1" "$(tail -n 1 "$TEST_TMP/moved-folder/claude-1.log")" "the log's last line"
  out_kept "$CR_DIR" claude-1.json
}

# A copy of the reply where a sandboxed command can write could become a link.
test_claude_review_makes_no_copy_a_link_could_replace() {
  cr_setup || return 0
  fake_linked_mktemp || { _fail fake_linked_mktemp; return 0; }
  cr_review
  cr_expect_ok "ok conversation=conv-1"
  out_kept "$CR_DIR"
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

# cr_codex: Codex's plugin by a link whose path needs no quotes, CR_PLUGIN, as its
# hooks keep one; the fake codex on PATH; and the rules that codex-rules prints for
# it, in CODEX_HOME.
cr_codex() {
  CR_PLUGIN="$TEST_TMP/data/current"
  export STUB_CODEX_DIR="$TEST_TMP/codex" CODEX_HOME="$TEST_TMP/codex-home"
  mkdir -p "$TEST_TMP/data" "$CODEX_HOME/rules" && ln -s "$CODEX" "$CR_PLUGIN" &&
    ln -s "$STUB_DIR/codex" "$TEST_TMP/stubbin/codex" &&
    bash "$CR_PLUGIN/bin/codex-rules" > "$CODEX_HOME/rules/emce-toolbox.rules" || { _fail cr_codex; return 1; }
}

# cr_check <args>: Codex's review-check, run by CR_PLUGIN's path from CR_REPO.
cr_check() {
  CR_OUT=$(cd "$CR_REPO" && bash "$CR_PLUGIN/bin/review-check" "$@")
  CR_RC=$?
}

# cr_missing <command>: what review-check says when no rule lets it run.
cr_missing() {
  printf 'fail no rule lets %s run: the owner installs the rules with mkdir -p "%s" && %s/bin/codex-rules > "%s/emce-toolbox.rules"' \
    "$1" "$CODEX_HOME/rules" "$CR_PLUGIN" "$CODEX_HOME/rules"
}

# The commands that review-check asks Codex about, one for each rule.
cr_samples() {
  printf '%s\n' 'git switch -c wave-1-a' 'git add a' 'git commit -m a' 'git worktree add .worktrees/a -b a HEAD' \
    'git -c status.showUntrackedFiles=normal worktree remove .worktrees/a' \
    'git merge --ff-only --no-overwrite-ignore a' 'git rebase main' 'git revert --no-edit a' \
    'git stash push --include-untracked -m a' 'git branch -d a' 'git -c core.editor=true rebase --continue' \
    'git -c core.editor=true revert --continue' "$CR_PLUGIN/bin/review-check claude" "$CR_PLUGIN/bin/claude-review --check" \
    "$CR_PLUGIN/bin/agy-review --check"
}

test_codex_rules_prints_the_rule_set_with_the_path_it_was_run_by() {
  local odd="$TEST_TMP/a\"b\\c"
  cr_setup || return 0
  cr_codex || return 0
  assert_eq "prefix_rule(pattern=[\"git\", \"switch\", \"-c\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"add\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"commit\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"worktree\", \"add\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"-c\", \"status.showUntrackedFiles=normal\", \"worktree\", \"remove\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"merge\", \"--ff-only\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"rebase\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"revert\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"stash\", \"push\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"branch\", \"-d\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"-c\", \"core.editor=true\", \"rebase\", \"--continue\"], decision=\"allow\")
prefix_rule(pattern=[\"git\", \"-c\", \"core.editor=true\", \"revert\", \"--continue\"], decision=\"allow\")
prefix_rule(pattern=[\"$CR_PLUGIN/bin/review-check\"], decision=\"allow\")
prefix_rule(pattern=[\"$CR_PLUGIN/bin/claude-review\"], decision=\"allow\")
prefix_rule(pattern=[\"$CR_PLUGIN/bin/agy-review\"], decision=\"allow\")" \
    "$(cat "$CODEX_HOME/rules/emce-toolbox.rules")" "the rules, by the link"
  ln -s "$CODEX" "$odd" || return 1
  assert_eq "prefix_rule(pattern=[\"$TEST_TMP/a\\\"b\\\\c/bin/agy-review\"], decision=\"allow\")" \
    "$(bash "$odd/bin/codex-rules" | tail -n 1)" "a rule for a path with a quote and a backslash"
}

# Codex's own reviewer is GPT, so its outside reviewer is Claude, and its third
# Gemini.
test_codex_review_check() {
  local args
  cr_setup || return 0
  cr_codex || return 0
  cr_check claude
  cr_expect_ok ok
  assert_eq "execpolicy check -r $CODEX_HOME/rules/emce-toolbox.rules -- git switch -c wave-1-a" \
    "$(paste -sd ' ' - < "$STUB_CODEX_DIR/1.args")" "the first command checked"
  assert_eq "$(cr_samples)" "$(for args in $(seq 15); do sed '1,/^--$/d' "$STUB_CODEX_DIR/$args.args" | paste -sd ' ' -; done)" \
    "the commands checked"
  export STUB_CLAUDE_AUTH='{"loggedIn": false}' STUB_CLAUDE_AUTH_EXIT=1
  cr_check claude
  cr_expect_fail "$CR_SIGNED_OUT"
  STUB_CODEX_DIR="$TEST_TMP/codex-usage"
  for args in "" codex agy "claude extra" "gemini extra"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    cr_check $args
    cr_expect_fail 'fail usage: review-check claude|gemini'
  done
  assert_no_file "$STUB_CODEX_DIR"
}

# Gemini reviews need agy's own check to pass, not claude's.
test_codex_review_check_gemini() {
  cr_setup || return 0
  cr_codex || return 0
  export STUB_AGY_DIR="$TEST_TMP/agy" TMPDIR="$TEST_TMP/tmp" STUB_CLAUDE_AUTH='{"loggedIn": false}' STUB_CLAUDE_AUTH_EXIT=1
  mkdir -p "$TMPDIR" && ln -s "$STUB_DIR/agy" "$TEST_TMP/stubbin/agy" || return 1
  cr_check gemini
  cr_expect_ok ok
  assert_eq "$(cr_samples)" "$(for args in $(seq 15); do sed '1,/^--$/d' "$STUB_CODEX_DIR/$args.args" | paste -sd ' ' -; done)" \
    "the commands checked"
  assert_eq models "$(head -n 1 "$STUB_AGY_DIR/1.args")" "agy's own check"
  export STUB_AGY_MODELS_EXIT=1 STUB_AGY_MODELS_ERR='Error: Please sign in to view available models.'
  cr_check gemini
  cr_expect_fail 'fail not signed in to agy: run agy'
}

# No rule matches a script by a quoted path.
test_codex_review_check_needs_a_path_without_quotes() {
  local reviewer
  cr_setup || return 0
  cr_codex || return 0
  CR_PLUGIN=$CODEX
  for reviewer in claude gemini; do
    cr_check "$reviewer"
    cr_expect_fail "fail the plugin's path needs quotes, so no rule can match its scripts: $CODEX"
  done
  assert_no_file "$STUB_CODEX_DIR"
}

test_codex_review_check_needs_codex() {
  cr_setup || return 0
  cr_codex || return 0
  rm "$TEST_TMP/stubbin/codex"
  cr_check claude
  cr_expect_fail 'fail codex not installed'
}

test_codex_review_check_names_each_missing_rule() {
  local rules n sample
  cr_setup || return 0
  cr_codex || return 0
  rules="$CODEX_HOME/rules/emce-toolbox.rules"
  mv "$rules" "$TEST_TMP/all.rules"
  n=0
  while IFS= read -r sample; do
    n=$((n + 1))
    sed "${n}d" "$TEST_TMP/all.rules" > "$rules"
    cr_check claude
    cr_expect_fail "$(cr_missing "$sample")"
  done < <(cr_samples)
  assert_eq 15 "$n" "the commands"
  rm "$rules"
  cr_check claude
  cr_expect_fail "$(cr_missing "git switch -c wave-1-a")"
  rmdir "$CODEX_HOME/rules"
  cr_check claude
  cr_expect_fail "$(cr_missing "git switch -c wave-1-a")"
  assert_eq 120 "$(cat "$STUB_CODEX_DIR/count")" "the commands checked"
}

# The rules of the owner's Codex home and of the repository count, in that order.
test_codex_review_check_reads_every_rules_file() {
  local home="$TEST_TMP/home"
  cr_setup || return 0
  cr_codex || return 0
  mkdir -p "$CR_REPO/.codex/rules" "$home/.codex" || return 1
  sed -n '1,7p' "$CODEX_HOME/rules/emce-toolbox.rules" > "$CODEX_HOME/rules/a.rules"
  sed -n '8,13p' "$CODEX_HOME/rules/emce-toolbox.rules" > "$CR_REPO/.codex/rules/project.rules"
  sed -n '14,15p' "$CODEX_HOME/rules/emce-toolbox.rules" > "$CODEX_HOME/rules/emce-toolbox.rules.new"
  mv "$CODEX_HOME/rules/emce-toolbox.rules.new" "$CODEX_HOME/rules/emce-toolbox.rules"
  mkdir "$CODEX_HOME/rules/dir.rules" && printf 'not rules\n' > "$CODEX_HOME/rules/notes.txt"
  cr_check claude
  cr_expect_ok ok
  assert_eq "execpolicy check -r $CODEX_HOME/rules/a.rules -r $CODEX_HOME/rules/emce-toolbox.rules -r $CR_REPO/.codex/rules/project.rules -- git switch -c wave-1-a" \
    "$(paste -sd ' ' - < "$STUB_CODEX_DIR/1.args")" "the first command checked"
  mv "$CODEX_HOME/rules" "$home/.codex/rules"
  CR_OUT=$(cd "$CR_REPO" && env -u CODEX_HOME HOME="$home" bash "$CR_PLUGIN/bin/review-check" claude)
  CR_RC=$?
  cr_expect_ok ok
  rm -r "$CR_REPO/.codex"
  CR_OUT=$(cd "$CR_REPO" && env -u CODEX_HOME HOME="$home" bash "$CR_PLUGIN/bin/review-check" claude)
  CR_RC=$?
  cr_expect_fail "fail no rule lets git revert --no-edit a run: the owner installs the rules with mkdir -p \"$home/.codex/rules\" && $CR_PLUGIN/bin/codex-rules > \"$home/.codex/rules/emce-toolbox.rules\""
}

# Codex loads no linked rules file.
test_codex_review_check_skips_a_linked_rules_file() {
  cr_setup || return 0
  cr_codex || return 0
  mv "$CODEX_HOME/rules/emce-toolbox.rules" "$TEST_TMP/all.rules"
  mkdir -p "$CR_REPO/.codex/rules" || return 1
  ln -s "$TEST_TMP/all.rules" "$CODEX_HOME/rules/emce-toolbox.rules"
  ln -s "$TEST_TMP/all.rules" "$CR_REPO/.codex/rules/project.rules"
  cr_check claude
  cr_expect_fail "$(cr_missing "git switch -c wave-1-a")"
  assert_no_file "$STUB_CODEX_DIR"
}

test_codex_review_check_names_a_conflicting_rule() {
  cr_setup || return 0
  cr_codex || return 0
  printf 'prefix_rule(pattern=["git", "rebase"], decision="prompt")\n' > "$CODEX_HOME/rules/default.rules"
  cr_check claude
  cr_expect_fail "fail a rule makes git rebase main prompt, which the plugin's rules can't change"
  rm "$CODEX_HOME/rules/default.rules"
  mkdir -p "$CR_REPO/.codex/rules" &&
    printf 'prefix_rule(pattern=["git", "add", "a"], decision="forbidden")\n' > "$CR_REPO/.codex/rules/project.rules"
  cr_check claude
  cr_expect_fail "fail a rule makes git add a forbidden, which the plugin's rules can't change"
}

test_codex_review_check_quotes_an_error_reading_the_rules() {
  cr_setup || return 0
  cr_codex || return 0
  printf 'prefix_rule(pattern=["git"], decision="allow")\n' > "$CODEX_HOME/rules/locked.rules"
  chmod 000 "$CODEX_HOME/rules/locked.rules"
  cr_check claude
  cr_expect_fail "fail codex execpolicy check failed: Error: failed to read policy at $CODEX_HOME/rules/locked.rules"
}

# A rules file that fails to parse makes Codex drop every rule.
test_codex_review_check_names_a_rules_file_that_fails_to_parse() {
  cr_setup || return 0
  cr_codex || return 0
  printf '# The owner'"'"'s\nprefix_rule(pattern=["git", "status"], decision="allow")\ngarbage(\n' > "$CODEX_HOME/rules/mine.rules"
  cr_check claude
  cr_expect_fail "fail codex execpolicy check failed: Error: failed to parse policy at $CODEX_HOME/rules/mine.rules"
  fake_command codex 'printf "warming up\n  the end  \n\n" >&2; exit 3'
  cr_check claude
  cr_expect_fail "fail codex execpolicy check failed: the end  "
}
