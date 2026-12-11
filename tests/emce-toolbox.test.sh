#!/bin/bash
# The plugin's offline tests. No network, never the real claude, agy or codex.
#
# Usage: bash tests/emce-toolbox.test.sh [area...]
#   Builds the Claude Code plugin in PLUGIN, Antigravity's in ANTIGRAVITY and
#   Codex's in CODEX, for the tests to read.
#   Sources tests/test-<area>.sh for each area named (all tests/test-*.sh when
#   none), then runs every test_* function in its own subshell with a fresh
#   TEST_TMP. Prints PASS/FAIL per test; exits 1 if any test failed.

set -u

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

suite_base="${TMPDIR:-/tmp}"
suite_base="${suite_base%/}"
SUITE_TMP=$(mktemp -d "$suite_base/emce-toolbox-tests.XXXXXX") || exit 1
SUITE_TMP=$(cd "$SUITE_TMP" && pwd -P) || exit 1
trap 'rm -rf "$SUITE_TMP"' EXIT

SAFE_PATH=$(path_without claude agy codex) || exit 1

area_files=()
if [ "$#" -eq 0 ]; then
  for file in "$TESTS_DIR"/test-*.sh; do
    [ -f "$file" ] && area_files+=("$file")
  done
else
  for area in "$@"; do
    if [ ! -f "$TESTS_DIR/test-$area.sh" ]; then
      printf 'unknown test area: %s (no %s)\n' "$area" "$TESTS_DIR/test-$area.sh"
      exit 1
    fi
    area_files+=("$TESTS_DIR/test-$area.sh")
  done
fi

PLUGIN="$SUITE_TMP/plugin"
# With a space, so that its scripts are tested at such a path.
ANTIGRAVITY="$SUITE_TMP/antigravity plugin"
CODEX="$SUITE_TMP/codex plugin"
build_plugin() {
  local built
  built=$("$REPO_ROOT/tools/build" "$1" "$2") && return
  printf '%s\n' "$built"
  exit 1
}
build_plugin claude-code "$PLUGIN"
build_plugin antigravity "$ANTIGRAVITY"
build_plugin codex "$CODEX"

for file in ${area_files[@]+"${area_files[@]}"}; do
  . "$file"
done

tests=$(declare -F | sed -n 's/^declare -f \(test_[A-Za-z0-9_]*\)$/\1/p')
if [ -z "$tests" ]; then
  printf 'no tests found\n'
  exit 1
fi

failed=0
for name in $tests; do
  test_dir="$SUITE_TMP/$name"
  mark="$SUITE_TMP/$name.failed"
  log="$SUITE_TMP/$name.log"
  mkdir "$test_dir"
  (
    TEST_TMP="$test_dir"
    TEST_FAIL_MARK="$mark"
    # No test can reach the real claude, agy or codex, even one that forgets
    # its stubs.
    PATH="$SAFE_PATH"
    hash -r
    cd "$TEST_TMP" || exit 2
    "$name"
  ) > "$log" 2>&1
  rc=$?
  if [ "$rc" -eq 0 ] && [ ! -e "$mark" ]; then
    printf 'PASS %s\n' "$name"
    grep '^  NOTE: ' "$log" || true
  else
    printf 'FAIL %s\n' "$name"
    cat "$log"
    if [ "$rc" -ne 0 ]; then
      printf '  (test exited with status %s)\n' "$rc"
    fi
    failed=$((failed + 1))
  fi
  rm -rf "$test_dir"
done

if [ "$failed" -gt 0 ]; then
  printf '%s test(s) failed\n' "$failed"
  exit 1
fi
exit 0
