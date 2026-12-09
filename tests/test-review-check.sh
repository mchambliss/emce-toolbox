# Tests for `bin/review-check`. Sourced by tests/emce-toolbox.test.sh.

RC_G='"Runs the `agy` and `codex` CLIs."'
RC_USAGE='fail usage: review-check agy|codex'

# rc_setup: stub claude and codex in $TEST_TMP/rcbin, first on PATH.
rc_setup() {
  mkdir -p "$TEST_TMP/rcbin" || return 1
  export RC_CONFIG="$TEST_TMP/rc-config.json"
  export RC_CODEX_LOG="$TEST_TMP/rc-codex.log"
  cat > "$TEST_TMP/rcbin/claude" <<'STUB'
#!/bin/sh
if [ "$*" = "auto-mode config" ]; then
  cat "$RC_CONFIG"
  exit "${RC_CLAUDE_EXIT:-0}"
fi
exit 64
STUB
  cat > "$TEST_TMP/rcbin/codex" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >> "$RC_CODEX_LOG"
if [ "$*" = "login status" ]; then
  exit "${RC_CODEX_LOGIN_EXIT:-0}"
fi
exit 0
STUB
  chmod +x "$TEST_TMP/rcbin/claude" "$TEST_TMP/rcbin/codex" || return 1
  PATH="$TEST_TMP/rcbin:$SAFE_PATH"
  hash -r
}

# rc_rules <allow JSON array> <environment JSON array>
rc_rules() {
  printf '{"allow":%s,"environment":%s,"soft_deny":[],"hard_deny":[]}\n' "$1" "$2" > "$RC_CONFIG"
}

# rc_run <args>: sets RC_OUT and RC_RC; asserts that stdout is one line.
rc_run() {
  RC_OUT=$(bash "$REPO_ROOT/bin/review-check" "$@")
  RC_RC=$?
  assert_eq 1 "$(printf '%s\n' "$RC_OUT" | wc -l | tr -d ' ')" "stdout lines"
}

# rc_expect <line> <exit> <args>
rc_expect() {
  local line="$1" rc="$2"
  shift 2
  rc_run "$@"
  assert_eq "$line" "$RC_OUT" "review-check $*"
  assert_exit "$rc" "$RC_RC"
}

rc_no_allow() { printf 'fail no auto mode allow rule names %s: add the README'"'"'s auto mode rules to ~/.claude/settings.json\n' "$1"; }
rc_no_env() { printf 'fail no auto mode environment rule names %s: add the README'"'"'s auto mode rules to ~/.claude/settings.json\n' "$1"; }

test_review_check_ok() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  rc_expect ok 0 agy
  rc_expect ok 0 codex
}

test_review_check_missing_allow() {
  rc_setup || return 1
  rc_rules '["$defaults"]' "[$RC_G]"
  rc_expect "$(rc_no_allow agy)" 1 agy
}

test_review_check_missing_environment() {
  rc_setup || return 1
  rc_rules "[$RC_G]" '[]'
  rc_expect "$(rc_no_env codex)" 1 codex
}

test_review_check_longer_word() {
  rc_setup || return 1
  rc_rules '["Runs agy-review, codexes and agyx."]' "[$RC_G]"
  rc_expect "$(rc_no_allow agy)" 1 agy
  rc_expect "$(rc_no_allow codex)" 1 codex
}

test_review_check_soft_deny_only() {
  rc_setup || return 1
  printf '{"allow":[],"environment":[],"soft_deny":[%s],"hard_deny":[]}\n' "$RC_G" > "$RC_CONFIG"
  rc_expect "$(rc_no_allow agy)" 1 agy
}

test_review_check_punctuation() {
  rc_setup || return 1
  rc_rules '["Use (codex), `agy`, then stop."]' '["agy, codex."]'
  rc_expect ok 0 agy
  rc_expect ok 0 codex
}

test_review_check_case() {
  rc_setup || return 1
  rc_rules '["AGY and Codex"]' '["agy and CODEX"]'
  rc_expect ok 0 agy
  rc_expect ok 0 codex
}

test_review_check_claude_missing() {
  rc_setup || return 1
  rm "$TEST_TMP/rcbin/claude"
  PATH="$TEST_TMP/rcbin:$SAFE_PATH"
  hash -r
  rc_rules "[$RC_G]" "[$RC_G]"
  rc_expect 'fail cannot read auto mode rules: claude not found' 1 agy
}

test_review_check_claude_fails() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  export RC_CLAUDE_EXIT=3
  rc_expect 'fail cannot read auto mode rules: claude auto-mode config exited 3' 1 agy
}

test_review_check_unexpected_output() {
  rc_setup || return 1
  local want='fail cannot read auto mode rules: unexpected output'
  printf 'Update available!\n{"allow":[],"environment":[]}\n' > "$RC_CONFIG"
  rc_expect "$want" 1 agy
  printf '{"allow":"x","environment":[]}\n' > "$RC_CONFIG"
  rc_expect "$want" 1 agy
  printf '{"allow":[1],"environment":[]}\n' > "$RC_CONFIG"
  rc_expect "$want" 1 agy
}

test_review_check_jq_missing() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  PATH="$TEST_TMP/rcbin:$(path_without jq)"
  hash -r
  rc_expect 'fail jq not installed' 1 agy
}

test_review_check_codex_missing() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  rm "$TEST_TMP/rcbin/codex"
  PATH="$TEST_TMP/rcbin:$SAFE_PATH"
  hash -r
  rc_expect 'fail codex not installed' 1 codex
}

test_review_check_codex_signed_out() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  export RC_CODEX_LOGIN_EXIT=1
  rc_expect 'fail not signed in to codex: run codex login' 1 codex
}

test_review_check_rules_first() {
  rc_setup || return 1
  rc_rules '["agy only"]' "[$RC_G]"
  rc_expect "$(rc_no_allow codex)" 1 codex
  assert_eq "" "$(cat "$RC_CODEX_LOG" 2> /dev/null)" "codex log"
}

test_review_check_agy_ignores_codex() {
  rc_setup || return 1
  rc_rules "[$RC_G]" "[$RC_G]"
  rc_expect ok 0 agy
  assert_no_file "$RC_CODEX_LOG"
  rm "$TEST_TMP/rcbin/codex"
  PATH="$TEST_TMP/rcbin:$SAFE_PATH"
  hash -r
  rc_expect ok 0 agy
}

test_review_check_usage() {
  rc_setup || return 1
  rc_expect "$RC_USAGE" 1
  rc_expect "$RC_USAGE" 1 gemini
  rc_expect "$RC_USAGE" 1 agy extra
}

# The README's auto mode block satisfies the check.
test_review_check_readme_rules() {
  local block="$TEST_TMP/readme-rules.json"
  rc_setup || return 1
  awk '/^```json$/ { fence = 1; buf = ""; next }
    fence && /^```$/ { if (buf ~ /"autoMode"/) { printf "%s", buf; exit } fence = 0; next }
    fence { buf = buf $0 "\n" }' "$REPO_ROOT/README.md" > "$block"
  jq -e .autoMode "$block" > /dev/null || { _fail "README.md has no json block with autoMode"; return; }
  jq .autoMode "$block" > "$RC_CONFIG"
  rc_expect ok 0 agy
  rc_expect ok 0 codex
}
