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

# out_escape <way> <review folder>: prints an --out for a review into that folder,
# under a working tree's .toolbox/, that leads out of .toolbox/ to
# $TEST_TMP/outside, where mine.md holds "mine". The ways: outside, climbs,
# linked-folder, linked-out, linked-json, and linked-toolbox, which moves
# .toolbox/ there and links it.
out_escape() {
  local dir=$2 outside="$TEST_TMP/outside"
  mkdir -p "$outside" && printf 'mine\n' > "$outside/mine.md" || return 1
  case $1 in
    outside) printf '%s\n' "$outside/review-1.md" ;;
    climbs) printf '%s\n' "$dir/../../review-1.md" ;;
    linked-folder) ln -s "$outside" "$dir/out" && printf '%s\n' "$dir/out/review-1.md" ;;
    linked-out) ln -s "$outside/mine.md" "$dir/review-1.md" && printf '%s\n' "$dir/review-1.md" ;;
    linked-json) ln -s "$outside/mine.md" "$dir/review-1.json" && printf '%s\n' "$dir/review-1.md" ;;
    linked-toolbox) mv "${dir%/*}" "$outside/toolbox" && ln -s "$outside/toolbox" "${dir%/*}" &&
      printf '%s\n' "$dir/review-1.md" ;;
    *) return 1 ;;
  esac
}

# out_swap <review folder> <review file> <reply JSON>: prints a command that
# moves the review file to $TEST_TMP/moved-file and links its name to
# $TEST_TMP/outside/mine.md, which holds "mine", then moves the folder to
# $TEST_TMP/moved-folder and links its name to $TEST_TMP/outside. There, the
# reply JSON is under the review's .json name, and the review's name is a link
# to mine.md, so a review that reads the reply by path reaches a write.
out_swap() {
  local outside="$TEST_TMP/outside"
  mkdir -p "$outside" && printf 'mine\n' > "$outside/mine.md" &&
    printf '%s\n' "$3" > "$outside/${2%.md}.json" && ln -s "$outside/mine.md" "$outside/$2" || return 1
  printf 'mv %q %q && ln -s %q %q && mv %q %q && ln -s %q %q\n' \
    "$1/$2" "$TEST_TMP/moved-file" "$outside/mine.md" "$1/$2" \
    "$1" "$TEST_TMP/moved-folder" "$outside" "$1"
}

# fake_linked_mktemp: a fake mktemp that, as a sandboxed command could, leaves a
# link to $TEST_TMP/outside/mine.md, which holds "mine", where it says it made
# the file.
fake_linked_mktemp() {
  mkdir -p "$TEST_TMP/outside" && printf 'mine\n' > "$TEST_TMP/outside/mine.md" || return 1
  fake_command mktemp "ln -s '$TEST_TMP/outside/mine.md' '$TEST_TMP/copy' && printf '%s\n' '$TEST_TMP/copy'"
}

# out_kept <review folder> [<reply JSON's name>]: fails unless $TEST_TMP/outside
# holds no file but mine.md, as it was, a prompt that out_escape moved there and
# the reply that out_swap put there, and the working tree's top no review file.
out_kept() {
  assert_eq "" "$(find "$TEST_TMP/outside" -type f ! -name mine.md ! -name prompt-1.md ! -name "${2:-prompt-1.md}")" "the files outside"
  assert_eq mine "$(cat "$TEST_TMP/outside/mine.md")" "the file outside"
  assert_eq "" "$(cd "$1/../.." && ls review-1.* 2> /dev/null)" "review files at the working tree's top"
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

# toml_json <file>: the TOML file as JSON, for jq.
toml_json() {
  python3 -I -c 'import json, sys, tomllib; json.dump(tomllib.load(open(sys.argv[1], "rb")), sys.stdout)' "$1"
}

# fake_command <command> <script>: puts a fake <command> first on PATH.
fake_command() {
  mkdir -p "$TEST_TMP/fakebin"
  printf '#!/bin/sh\n%s\n' "$2" > "$TEST_TMP/fakebin/$1"
  chmod +x "$TEST_TMP/fakebin/$1"
  PATH="$TEST_TMP/fakebin:$PATH"
  hash -r
}

# fake_df <used> <available> [args file]: puts a fake `df` first on PATH that
# prints POSIX `df -Pk` output with those Used and Available fields. When
# [args file] is given, records the arguments it received there.
fake_df() {
  local used=$1 avail=$2 args_file=${3:-} total=1000 cap=50 record=""
  case "$used:$avail" in
    *[!0-9:]* | :* | *:) ;;
    *)
      total=$((used + avail))
      [ "$total" -gt 0 ] && cap=$((used * 100 / total)) ;;
  esac
  [ -z "$args_file" ] || record="printf '%s\n' \"\$@\" > '$args_file'"$'\n'
  fake_command df "${record}printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/disk1 %s %s %s %s%% /\n' '$total' '$used' '$avail' '$cap'"
}

# ---------------------------------------------------------------------------
# Hooks.

# The startup text of Claude Code and of Codex, in the order a session gets it.
HOOK_STARTUP="rules.md harness/rules.md harness/shell.md habits.md contracts/standard.md"
HOOK_CODEX_STARTUP="rules.md harness/rules.md harness/worktree.md harness/shell.md habits.md contracts/standard.md"

# hook_plugin [<plugin>]: a copy of the manifest, hooks, scripts and libraries of
# the plugin ($PLUGIN unless given), with short startup text, in a folder whose
# name holds a space and an &. Prints its path.
hook_plugin() {
  local root="$TEST_TMP/a & b/plugin" from=${1:-$PLUGIN} manifest
  mkdir -p "$root/harness" "$root/contracts" || return 1
  cp -R "$from/hooks" "$from/bin" "$from/lib" "$root/" || return 1
  for manifest in "$from/plugin.json" "$from/.claude-plugin"; do
    [ ! -e "$manifest" ] || cp -R "$manifest" "$root/" || return 1
  done
  printf 'Read `@ROOT@/steps/one.md`, then `@ROOT@/steps/two.md`.\n' > "$root/rules.md"
  printf 'Pick a model.\n' > "$root/harness/rules.md"
  printf 'Start with `cd "<worktree>" && `.\n' > "$root/harness/worktree.md"
  printf 'Keep it plain: no $? or groups.\n' > "$root/harness/shell.md"
  printf 'Say "done" & mean it.\n\n\tC:\\new\n' > "$root/habits.md"
  printf '## The standard\n\nTest\t& fix.\n' > "$root/contracts/standard.md"
  printf '%s\n' "$root"
}

# hook_text <file>: what hook_plugin wrote there, with @ROOT@ filled in.
hook_text() {
  case "$1" in
    rules.md) printf '%s' "Read \`$TEST_TMP/a & b/plugin/steps/one.md\`, then \`$TEST_TMP/a & b/plugin/steps/two.md\`." ;;
    harness/rules.md) printf '%s' 'Pick a model.' ;;
    harness/worktree.md) printf '%s' 'Start with `cd "<worktree>" && `.' ;;
    harness/shell.md) printf '%s' 'Keep it plain: no $? or groups.' ;;
    habits.md) printf '%s' "Say \"done\" & mean it."$'\n\n\t'"C:\\new" ;;
    contracts/standard.md) printf '%s' "## The standard"$'\n\n'"Test"$'\t'"& fix." ;;
  esac
}

# hook_join <file>...: their texts, with a blank line between each two.
hook_join() {
  local file text=""
  for file in "$@"; do text+="$(hook_text "$file")"$'\n\n'; done
  printf '%s' "${text%$'\n\n'}"
}

# hook_build <working tree>: an unfinished build there.
hook_build() {
  mkdir -p "$1/.toolbox/thing" || return 1
  printf '# Ledger: docs/specs/thing.md\nTask 1.1: done (abc)\n' > "$1/.toolbox/thing/progress.md"
}

# assert_session_start_disk_check <runner> <root>: checks a SessionStart
# disk-check hook across startup, clear, resume, fork, compact, enough space and
# no tools. <runner> runs `<runner> <source> <root> [path]` and sets HOOK_DISK_OUT.
assert_session_start_disk_check() {
  local runner=$1 root=$2 source
  fake_df 90000000 10000000
  for source in startup clear; do
    "$runner" "$source" "$root"
    assert_eq 2 "${#HOOK_DISK_OUT[@]}" "hooks run on $source"
    assert_contains "${HOOK_DISK_OUT[1]}" "10% (9.5 GB free)" "disk note on $source"
    assert_contains "${HOOK_DISK_OUT[1]}" '`Run machine-cleanup.`' "disk note prompt on $source"
  done
  for source in resume fork; do
    "$runner" "$source" "$root"
    assert_eq 1 "${#HOOK_DISK_OUT[@]}" "hooks run on $source"
  done
  "$runner" compact "$root"
  assert_eq 2 "${#HOOK_DISK_OUT[@]}" "hooks run on compact"

  fake_df 85000000 15000000
  for source in startup clear; do
    "$runner" "$source" "$root"
    assert_eq 2 "${#HOOK_DISK_OUT[@]}" "hooks run on $source"
    assert_eq "" "${HOOK_DISK_OUT[1]}" "no disk note on $source with enough space"
  done

  "$runner" startup "$root" "$TEST_TMP/no-such-dir"
  assert_eq 2 "${#HOOK_DISK_OUT[@]}" "hooks run on startup without tools"
  assert_eq "" "${HOOK_DISK_OUT[1]}" "no disk note without df"
}
