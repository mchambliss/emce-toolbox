# Tests for `bin/build-status`. Sourced by tests/emce-toolbox.test.sh.

# bs_ledger <working tree> <name> [line...]: writes the ledger of a build of
# docs/specs/<name>.md.
bs_ledger() {
  local dir="$1/.toolbox/$2" name="$2"
  shift 2
  mkdir -p "$dir" || return 1
  printf '%s\n' "# Ledger: docs/specs/$name.md" "$@" > "$dir/progress.md"
}

# bs_run <directory> [argument]: sets BS_OUT, with its trailing newlines, and
# asserts exit 0.
bs_run() {
  local dir="$1"
  shift
  BS_OUT=$(cd "$dir" && "$REPO_ROOT/bin/build-status" "$@"; printf 'rc=%s' "$?")
  assert_exit 0 "${BS_OUT##*rc=}"
  BS_OUT=${BS_OUT%rc=*}
}

test_build_status_shows_only_the_unfinished_build() {
  local repo
  repo=$(new_repo) || return 1
  bs_ledger "$repo" done-one 'Task 1.1: done (abc)' 'Finished: abc'
  bs_ledger "$repo" open-one 'Task 1.1: done (def)' 'Ruling: say Finished: later — why — none'
  bs_run "$repo"
  assert_eq "Unfinished build in $repo
Spec: docs/specs/open-one.md
Ledger: $repo/.toolbox/open-one/progress.md

# Ledger: docs/specs/open-one.md
Task 1.1: done (def)
Ruling: say Finished: later — why — none
" "$BS_OUT" "build-status"
}

test_build_status_prints_nothing_without_a_build() {
  local repo
  repo=$(new_repo) || return 1
  bs_run "$repo"
  assert_eq "" "$BS_OUT" "no ledger"
  bs_ledger "$repo" done-one 'Finished: abc'
  bs_run "$repo"
  assert_eq "" "$BS_OUT" "only a finished build"
  mkdir "$TEST_TMP/plain"
  bs_ledger "$TEST_TMP/plain" stray
  bs_run "$TEST_TMP/plain"
  assert_eq "" "$BS_OUT" "outside a git repository"
}

test_build_status_without_git() {
  local repo
  repo=$(new_repo) || return 1
  bs_ledger "$repo" open-one
  PATH=$(path_without git)
  bs_run "$repo"
  assert_eq "" "$BS_OUT" "no git"
}

test_build_status_linked_worktree() {
  local repo linked other
  repo=$(new_repo) || return 1
  linked="$TEST_TMP/linked tree"
  other="$TEST_TMP/other"
  git -C "$repo" worktree add -q -b linked "$linked" || return 1
  git -C "$repo" worktree add -q -b other "$other" || return 1
  bs_ledger "$linked" in-linked
  mkdir "$repo/sub" "$linked/sub"

  bs_run "$repo/sub"
  assert_contains "$BS_OUT" "Unfinished build in $linked
Spec: docs/specs/in-linked.md
Ledger: $linked/.toolbox/in-linked/progress.md" "from the main checkout"
  bs_run "$repo" --here
  assert_eq "" "$BS_OUT" "from the main checkout, --here"
  bs_run "$other"
  assert_eq "" "$BS_OUT" "from another worktree"
  bs_run "$linked/sub" --here
  assert_contains "$BS_OUT" "Unfinished build in $linked" "from the worktree's subfolder, --here"

  bs_ledger "$repo" in-main
  bs_run "$repo"
  assert_eq 2 "$(printf '%s' "$BS_OUT" | grep -c '^Unfinished build in ')" "builds shown from the main checkout"
  bs_run "$linked"
  assert_not_contains "$BS_OUT" in-main "from the worktree, the main checkout's build"
}

test_build_status_spec_path_with_a_space() {
  local repo
  repo=$(new_repo) || return 1
  bs_ledger "$repo" '2026-12-08-my topic'
  bs_run "$repo"
  assert_contains "$BS_OUT" "Spec: docs/specs/2026-12-08-my topic.md
Ledger: $repo/.toolbox/2026-12-08-my topic/progress.md
" "build-status"
}

test_build_status_leaves_long_ledgers_out() {
  local repo short pad
  repo=$(new_repo) || return 1
  short="Unfinished build in $repo
Spec: docs/specs/long.md
Ledger: $repo/.toolbox/long/progress.md

# Ledger: docs/specs/long.md

"
  pad=$(printf '%*s' "$((8000 - ${#short}))" '' | tr ' ' x)
  bs_ledger "$repo" long "$pad"
  bs_run "$repo"
  assert_eq 8000 "${#BS_OUT}" "characters printed at the limit"
  assert_contains "$BS_OUT" "$pad" "the ledger at the limit"

  bs_ledger "$repo" long "${pad}x"
  bs_ledger "$repo" second
  bs_run "$repo"
  assert_eq "Unfinished build in $repo
Spec: docs/specs/long.md
Ledger: $repo/.toolbox/long/progress.md

Unfinished build in $repo
Spec: docs/specs/second.md
Ledger: $repo/.toolbox/second/progress.md

Read each ledger in full.
" "$BS_OUT" "over the limit"
}
