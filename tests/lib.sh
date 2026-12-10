# Shared helpers for the plugin's offline tests.
# Sourced by tests/emce-toolbox.test.sh; every tests/test-<area>.sh may use them.
# Must run on macOS bash 3.2 and stay safe under `set -u`.

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TESTS_DIR="$REPO_ROOT/tests"
STUB_DIR="$TESTS_DIR/stub"

# ---------------------------------------------------------------------------
# Assertions. Each prints "  FAIL: …", marks the current test failed (the
# runner sets TEST_FAIL_MARK) and returns 1.

_fail() {
  printf '  FAIL: %s\n' "$*"
  if [ -n "${TEST_FAIL_MARK:-}" ]; then
    : > "$TEST_FAIL_MARK"
  fi
  return 1
}

assert_eq() {
  [ "$1" = "$2" ] && return 0
  _fail "${3:-values differ}: expected [$1], got [$2]"
}

assert_contains() {
  case "$1" in *"$2"*) return 0 ;; esac
  _fail "${3:-text missing}: [$2] not found in [$1]"
}

assert_not_contains() {
  case "$1" in *"$2"*) ;; *) return 0 ;; esac
  _fail "${3:-unexpected text}: [$2] found in [$1]"
}

assert_exit() {
  [ "$1" = "$2" ] && return 0
  _fail "exit code: expected $1, got $2"
}

assert_file() {
  if [ -e "$1" ] || [ -L "$1" ]; then return 0; fi
  _fail "file missing: $1"
}

assert_no_file() {
  if [ -e "$1" ] || [ -L "$1" ]; then _fail "file should not exist: $1"; return 1; fi
  return 0
}

# plugin_text <plugin>: all the text that agents read in a built plugin.
plugin_text() {
  find "$1" -name '*.md' ! -path "$1/README.md" -exec cat {} +
}

# ---------------------------------------------------------------------------
# Repositories and PATH control.

# new_repo [parent]: creates a git repo with one commit of README.md under
# parent (default $TEST_TMP) and prints its path. Its local config turns off
# commit signing and hooks, so the user's global git config cannot make its
# commits fail.
new_repo() {
  local parent="${1:-$TEST_TMP}" dir
  mkdir -p "$parent" || return 1
  dir=$(mktemp -d "$parent/repo.XXXXXX") || return 1
  git -C "$dir" init -q -b main || return 1
  git -C "$dir" config user.name "Toolbox Test"
  git -C "$dir" config user.email "emce-toolbox-test@example.invalid"
  git -C "$dir" config commit.gpgsign false
  git -C "$dir" config core.hooksPath /dev/null
  printf '# Test repository\n' > "$dir/README.md"
  git -C "$dir" add README.md || return 1
  git -C "$dir" commit -q -m "Initial commit" || return 1
  printf '%s\n' "$dir"
}

# path_without <tool>...: prints a new directory holding a symlink to every
# executable on the current PATH (first occurrence of a name wins), except
# each <tool> named. Use it as PATH to make those tools unavailable.
path_without() {
  local out rest entry file name tool skip names
  local links
  names=$(IFS=-; printf '%s' "$*")
  out=$(mktemp -d "${TEST_TMP:-${SUITE_TMP:-${TMPDIR:-/tmp}}}/path-without-$names.XXXXXX") || return 1
  rest="$PATH:"
  while [ -n "$rest" ]; do
    entry=${rest%%:*}
    rest=${rest#*:}
    case "$entry" in /*) ;; *) continue ;; esac
    [ -d "$entry" ] || continue
    links=()
    for file in "$entry"/*; do
      name=${file##*/}
      skip=no
      for tool in "$@"; do
        [ "$name" = "$tool" ] && skip=yes
      done
      [ "$skip" = yes ] && continue
      [ -f "$file" ] && [ -x "$file" ] || continue
      if [ -e "$out/$name" ] || [ -L "$out/$name" ]; then continue; fi
      links+=("$file")
    done
    if [ "${#links[@]}" -gt 0 ]; then
      ln -s "${links[@]}" "$out/" || return 1
    fi
  done
  printf '%s\n' "$out"
}

# fake_command <command> <script>: puts a fake <command> first on PATH.
fake_command() {
  mkdir -p "$TEST_TMP/fakebin"
  printf '#!/bin/sh\n%s\n' "$2" > "$TEST_TMP/fakebin/$1"
  chmod +x "$TEST_TMP/fakebin/$1"
  PATH="$TEST_TMP/fakebin:$PATH"
  hash -r
}
