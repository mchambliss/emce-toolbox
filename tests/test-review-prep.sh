# Tests for `bin/review-prep`. Sourced by tests/emce-toolbox.test.sh.

# rp_setup [spec name]: RP_REPO, on the branch feat/x one commit after main,
# with a committed spec at RP_SPEC.
rp_setup() {
  RP_REPO=$(new_repo) || return 1
  RP_SPEC="docs/specs/${1:-thing}.md"
  mkdir -p "$RP_REPO/docs/specs" "$RP_REPO/sub" || return 1
  printf 'Status: approved\n' > "$RP_REPO/$RP_SPEC"
  rp_commit "add the spec" || return 1
  RP_MAIN=$(rp_head)
  git -C "$RP_REPO" checkout -q -b feat/x || return 1
  printf 'one\n' > "$RP_REPO/one.txt"
  rp_commit "add one"
}

rp_commit() {
  git -C "$RP_REPO" add -A && git -C "$RP_REPO" commit -q -m "$1"
}

rp_head() { git -C "$RP_REPO" rev-parse HEAD; }

# rp_ledger [line...]: writes the ledger of a build of RP_SPEC; sets RP_LEDGER.
rp_ledger() {
  local name=${RP_SPEC##*/}
  RP_LEDGER="$RP_REPO/.toolbox/${name%.md}/progress.md"
  mkdir -p "${RP_LEDGER%/*}" || return 1
  printf '*\n' > "$RP_REPO/.toolbox/.gitignore"
  printf '%s\n' "# Ledger: $RP_SPEC" "$@" > "$RP_LEDGER"
}

# The plugin files that review-prep fills in whole: all of them in a spec
# prompt, and all but the form of a spec in a branch prompt.
RP_FILLS='contracts/standard.md contracts/spec.md contracts/findings.md harness/sandbox.md'
RP_BRANCH_FILLS='contracts/standard.md contracts/findings.md harness/sandbox.md'

# rp_plugin: RP_PLUGIN, a copy of review-prep and the templates, beside fill
# files of two sections that hold @SPEC@, & and backslashes, and a habits.md
# that isn't the standard; sets RP_BIN to the copy.
rp_plugin() {
  local file
  RP_PLUGIN="$TEST_TMP/plugin"
  mkdir -p "$RP_PLUGIN/bin" "$RP_PLUGIN/contracts" "$RP_PLUGIN/harness" &&
    cp "$REPO_ROOT/bin/review-prep" "$RP_PLUGIN/bin/" && cp -R "$REPO_ROOT/templates" "$RP_PLUGIN/" || return 1
  for file in $RP_FILLS; do
    printf '## %s\n\n%s text\n\n## After\n\nafter %s, @SPEC@ & \\1 a\\\\b\n' "$file" "$file" "$file" \
      > "$RP_PLUGIN/$file" || return 1
  done
  printf '## Testing and checking\n\nhabits text\n' > "$RP_PLUGIN/habits.md"
  RP_BIN="$RP_PLUGIN/bin/review-prep"
}

# rp_holds <root> <prompt> <file...>: asserts RP_PROMPT holds the whole text of
# each <file> under <root>.
rp_holds() {
  local root=$1 prompt=$2 file
  shift 2
  for file in "$@"; do
    assert_contains "$RP_PROMPT" "$(cat "$root/$file")" "$file in the $prompt prompt"
  done
}

# rp_run <args>: runs review-prep, or RP_BIN, in RP_CWD, or in RP_REPO; sets
# RP_OUT, RP_RC.
rp_run() {
  RP_OUT=$(cd "${RP_CWD:-$RP_REPO}" && "${RP_BIN:-$REPO_ROOT/bin/review-prep}" "$@" 2>&1)
  RP_RC=$?
}

# rp_expect <prompt path> [range]: asserts a successful run's whole output and
# sets RP_PROMPT to the prompt's text.
rp_expect() {
  assert_eq "prompt=$1${2:+
range=$2}" "$RP_OUT" "output"
  assert_exit 0 "$RP_RC"
  assert_file "$1" || return 1
  RP_PROMPT=$(cat "$1")
}

# rp_expect_fail <text>: asserts exit 1 and one "fail" line that holds <text>.
rp_expect_fail() {
  assert_exit 1 "$RP_RC"
  assert_eq 1 "$(printf '%s\n' "$RP_OUT" | wc -l | tr -d ' ')" "output lines of [$RP_OUT]"
  case "$RP_OUT" in
    "fail "*"$1"*) ;;
    *) _fail "expected a fail line with [$1], got [$RP_OUT]" ;;
  esac
}

test_review_prep_spec() {
  rp_setup || return 1
  RP_CWD="$RP_REPO/sub" rp_run spec --doc ../docs/specs/thing.md
  rp_expect "$RP_REPO/.toolbox/thing/review-spec.md" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/thing.md\`" "the spec's path"
  assert_not_contains "$RP_PROMPT" "wave 2" "a whole spec's prompt"
  assert_eq "" "$(git -C "$RP_REPO" status --porcelain)" "git status"

  printf 'stale\n' > "$RP_REPO/.toolbox/thing/review-spec.md"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/review-spec.md" || return
  assert_not_contains "$RP_PROMPT" stale "a second run's prompt"
}

test_review_prep_spec_wave() {
  rp_setup || return 1
  rp_run spec --doc "$RP_SPEC" --wave 2
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/review-spec.md" || return
  assert_contains "$RP_PROMPT" "wave 2" "the scope"
}

test_review_prep_branch_reads_the_ledger() {
  rp_setup || return 1
  rp_ledger 'Part: groups 1 and 2' 'Base: main' 'Ruling: Base: other — why — none'
  RP_CWD="$RP_REPO/sub" rp_run branch --ledger ../.toolbox/thing/progress.md
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "git diff $RP_MAIN..$(rp_head)" "the diff command"
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/thing.md\`" "the spec's path"
  assert_contains "$RP_PROMPT" "\`$RP_LEDGER\`" "the ledger's path"
  assert_contains "$RP_PROMPT" "groups 1 and 2" "the part"
}

test_review_prep_branch_options_win_over_the_ledger() {
  local first
  rp_setup || return 1
  first=$(rp_head)
  printf 'other\n' > "$RP_REPO/docs/specs/other.md"
  rp_commit "add another spec"
  rp_ledger 'Part: groups 1 and 2' 'Base: main'
  rp_run branch --ledger "$RP_LEDGER" --spec docs/specs/other.md --base "$first" --part 'group 3'
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$first..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/other.md\`" "the spec's path"
  assert_contains "$RP_PROMPT" "group 3" "the part"
  assert_not_contains "$RP_PROMPT" "groups 1 and 2" "the ledger's part"
}

test_review_prep_branch_after_a_rebase() {
  local moved
  rp_setup || return 1
  rp_ledger 'Base: main'
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$(rp_head)"
  git -C "$RP_REPO" checkout -q main
  printf 'two\n' > "$RP_REPO/two.txt"
  rp_commit "add two"
  moved=$(rp_head)
  git -C "$RP_REPO" checkout -q feat/x
  git -C "$RP_REPO" rebase -q main || return 1
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$moved..$(rp_head)" || return
  assert_not_contains "$RP_PROMPT" "$RP_MAIN" "the old base"
}

test_review_prep_branch_when_the_base_moved() {
  rp_setup || return 1
  git -C "$RP_REPO" checkout -q main
  printf 'two\n' > "$RP_REPO/two.txt"
  rp_commit "add two"
  git -C "$RP_REPO" checkout -q feat/x
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)"
}

test_review_prep_branch_without_commits() {
  rp_setup || return 1
  git -C "$RP_REPO" checkout -q -b empty main
  rp_ledger 'Base: main'
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect_fail "main"
  assert_no_file "$RP_REPO/.toolbox/thing/review-branch.md"
}

test_review_prep_build_with_uncommitted_work() {
  rp_setup || return 1
  rp_ledger 'Base: main'
  git -C "$RP_REPO" config status.showUntrackedFiles no
  printf 'two\n' > "$RP_REPO/two.txt"
  RP_CWD="$RP_REPO/sub" rp_run branch --ledger "$RP_LEDGER"
  rp_expect_fail "uncommitted"
  rp_commit "add two"
  printf 'changed\n' > "$RP_REPO/one.txt"
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect_fail "uncommitted"
  assert_no_file "$RP_REPO/.toolbox/thing/review-branch.md"

  # Outside a build, the uncommitted work may be the owner's.
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)"
}

test_review_prep_branch_without_spec_or_ledger() {
  rp_setup || return 1
  rp_run branch
  rp_expect_fail "--base"
  assert_no_file "$RP_REPO/.toolbox"
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "commit messages" "what to judge by"
  assert_eq "" "$(git -C "$RP_REPO" status --porcelain)" "git status"

  git -C "$RP_REPO" checkout -q --detach
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/detached/review-branch.md" "$RP_MAIN..$(rp_head)"
}

test_review_prep_agrees_with_build_status_on_a_space() {
  local folder="2026-12-08-my topic" out
  rp_setup "$folder" || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/$folder/review-spec.md"
  rp_ledger 'Base: main'
  out=$(cd "$RP_REPO" && "$REPO_ROOT/bin/build-status")
  assert_contains "$out" "Spec: docs/specs/$folder.md
Ledger: $RP_REPO/.toolbox/$folder/progress.md
" "build-status"
  rp_run branch --ledger "$RP_REPO/.toolbox/$folder/progress.md"
  rp_expect "$RP_REPO/.toolbox/$folder/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/$RP_SPEC\`" "the spec's path"
}

test_review_prep_fills_in_any_character() {
  local name='a&b|c\n $(id) @RANGE@' part='group 1 & \1 @SPEC@'
  rp_setup "$name" || return 1
  rp_ledger 'Base: main'
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/$name/review-spec.md" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/$name.md\`" "the spec's path"
  rp_run branch --ledger "$RP_LEDGER" --part "$part"
  rp_expect "$RP_REPO/.toolbox/$name/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`$RP_LEDGER\`" "the ledger's path"
  assert_contains "$RP_PROMPT" "$part" "the part"
}

test_review_prep_failures_change_nothing() {
  local args
  rp_setup || return 1
  for args in "" "other" "spec" "spec --doc" "spec --doc $RP_SPEC --wave" "spec --doc $RP_SPEC --wave ../x" \
    "spec --base main" "branch --base main --wave 1"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    rp_run $args
    rp_expect_fail "usage: review-prep "
  done
  rp_run spec --doc docs/specs/none.md
  rp_expect_fail "docs/specs/none.md"
  rp_run branch --ledger none/progress.md
  rp_expect_fail "none/progress.md"
  rp_run branch --base main --spec docs/specs/none.md
  rp_expect_fail "docs/specs/none.md"
  rp_run branch --base no-such-ref
  rp_expect_fail "no-such-ref"
  assert_no_file "$RP_REPO/.toolbox"

  rp_ledger 'Part: all of it'
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect_fail "--base"
  RP_SPEC=docs/specs/gone.md
  rp_ledger 'Base: main'
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect_fail "docs/specs/gone.md"
  assert_eq progress.md "$(ls -A "$RP_REPO/.toolbox/gone")" "files beside the ledger"

  mkdir "$TEST_TMP/plain"
  printf 'x\n' > "$TEST_TMP/plain/spec.md"
  RP_CWD="$TEST_TMP/plain" rp_run spec --doc spec.md
  rp_expect_fail "git repository"
}

test_review_prep_fills_in_each_file() {
  rp_groups || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/review-spec.md" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$REPO_ROOT" spec $RP_FILLS
  rp_run spec --doc "$RP_SPEC" --wave 2
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/review-spec.md" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$REPO_ROOT" wave $RP_FILLS
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$RP_SECOND" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$REPO_ROOT" branch $RP_BRANCH_FILLS
  assert_not_contains "$RP_PROMPT" "$(cat "$REPO_ROOT/contracts/spec.md")" "the branch prompt"
  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect "$RP_REPO/.toolbox/thing/review-group-2.md" "$RP_FIRST..$RP_SECOND" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$REPO_ROOT" group $RP_BRANCH_FILLS
}

test_review_prep_fills_in_each_file_as_written() {
  local file
  rp_setup || return 1
  rp_plugin || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/review-spec.md" || return
  for file in $RP_FILLS; do
    assert_contains "$RP_PROMPT" "## $file

$file text

## After

after $file, @SPEC@ & \1 a\\\\b
" "$file in the prompt"
  done
  assert_not_contains "$RP_PROMPT" "habits text" "the prompt"
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$RP_PLUGIN" branch $RP_BRANCH_FILLS
}

test_review_prep_without_a_fill_file() {
  local file args
  rp_groups || return 1
  for file in $RP_FILLS; do
    rp_plugin || return 1
    rm "$RP_PLUGIN/$file"
    for args in "spec --doc $RP_SPEC" "spec --doc $RP_SPEC --wave 2" "branch --ledger $RP_LEDGER" \
      "group --ledger $RP_LEDGER --group 1"; do
      case "$file $args" in "contracts/spec.md branch "* | "contracts/spec.md group "*) continue ;; esac
      # shellcheck disable=SC2086 # each case is split into its arguments
      rp_run $args
      assert_eq "fail cannot read $RP_PLUGIN/$file" "$RP_OUT" "the fail line without $file for $args"
      assert_exit 1 "$RP_RC"
    done
  done
  mkdir "$RP_PLUGIN/harness/sandbox.md"
  rp_run spec --doc "$RP_SPEC"
  assert_eq "fail cannot read $RP_PLUGIN/harness/sandbox.md" "$RP_OUT" "the fail line for a folder"
  assert_exit 1 "$RP_RC"
  assert_no_file "$RP_REPO/.toolbox/thing-wave-2"
  assert_eq progress.md "$(ls -A "$RP_REPO/.toolbox/thing")" "files beside the ledger"
}

test_review_prep_template_with_a_fill_that_has_no_file() {
  local kind template
  rp_setup || return 1
  rp_plugin || return 1
  for kind in spec branch; do
    printf 'Read @NOFILE@.\n' >> "$RP_PLUGIN/templates/$kind-review.md"
  done
  for kind in spec branch; do
    template="$RP_PLUGIN/templates/$kind-review.md"
    if [ "$kind" = spec ]; then rp_run spec --doc "$RP_SPEC"; else rp_run branch --base main; fi
    assert_eq "fail cannot fill in $template" "$RP_OUT" "the fail line for $kind"
    assert_exit 1 "$RP_RC"
  done
  assert_no_file "$RP_REPO/.toolbox"
}

test_review_prep_branch_without_the_form_of_a_spec() {
  rp_groups || return 1
  rp_plugin || return 1
  rm "$RP_PLUGIN/contracts/spec.md"
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$RP_SECOND"
  rp_run group --ledger "$RP_LEDGER" --group 1
  rp_expect "$RP_REPO/.toolbox/thing/review-group-1.md" "$RP_BASE..$RP_SECOND"
}

# rp_groups: two groups committed one after the other, on a ledger with a part
# of its own, where group 1 has a stray second line; sets RP_BASE, RP_FIRST
# and RP_SECOND.
rp_groups() {
  rp_setup || return 1
  RP_BASE=$(rp_head)
  printf 'two\n' > "$RP_REPO/two.txt"
  rp_commit "group 1" || return 1
  RP_FIRST=$(rp_head)
  printf 'three\n' > "$RP_REPO/three.txt"
  rp_commit "group 2" || return 1
  RP_SECOND=$(rp_head)
  rp_ledger 'Part: all of it' 'Base: main' "Group 11: from $RP_MAIN" "Group 1: from $RP_BASE" \
    "Group 2: from $RP_FIRST" "Group 1: from $RP_FIRST"
}

test_review_prep_group() {
  rp_groups || return 1
  RP_CWD="$RP_REPO/sub" rp_run group --ledger ../.toolbox/thing/progress.md --group 1 --tip HEAD~1
  rp_expect "$RP_REPO/.toolbox/thing/review-group-1.md" "$RP_BASE..$RP_FIRST" || return
  assert_contains "$RP_PROMPT" "\`$RP_BASE..$RP_FIRST\`" "the commits"
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/thing.md\`" "the spec's path"
  assert_contains "$RP_PROMPT" ": group 1
" "the part"
  assert_not_contains "$RP_PROMPT" "all of it" "the ledger's part"
  assert_contains "$RP_PROMPT" "\`$RP_LEDGER\`" "the ledger's path"
  assert_contains "$RP_PROMPT" "$(cat "$REPO_ROOT/contracts/standard.md")" "the standard in the group prompt"

  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect "$RP_REPO/.toolbox/thing/review-group-2.md" "$RP_FIRST..$RP_SECOND" || return
  assert_contains "$RP_PROMPT" ": group 2
" "the part"
}

test_review_prep_group_failures_change_nothing() {
  local args other
  rp_groups || return 1
  for args in "group" "group --group 1" "group --ledger $RP_LEDGER" "group --ledger $RP_LEDGER --group 2/x" \
    "group --ledger $RP_LEDGER --group -1" "group --ledger $RP_LEDGER --group 1 --base $RP_BASE" \
    "group --ledger $RP_LEDGER --group 1 --part x" "branch --base main --group 1" "branch --base main --tip HEAD"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    rp_run $args
    rp_expect_fail "usage: review-prep "
    assert_contains "$RP_OUT" "group --ledger <ledger> --group <n> [--tip <commit>]" "the usage line"
  done
  rp_run group --ledger "$RP_LEDGER" --group ""
  rp_expect_fail "usage: review-prep "

  git -C "$RP_REPO" checkout -q -b other main
  printf 'other\n' > "$RP_REPO/other.txt"
  rp_commit "add other"
  other=$(rp_head)
  git -C "$RP_REPO" checkout -q feat/x
  printf '%s\n' "Group 3: from no-such-ref" "Group 4: from $RP_BASE^{tree}" "Group 5: from $RP_SECOND" \
    "Group 6: from $other" >> "$RP_LEDGER"

  rp_run group --ledger "$RP_LEDGER" --group 7
  rp_expect_fail "no Group 7 line in $RP_LEDGER"
  rp_run group --ledger "$RP_LEDGER" --group 3
  rp_expect_fail "no-such-ref"
  rp_run group --ledger "$RP_LEDGER" --group 1 --tip no-such-ref
  rp_expect_fail "no-such-ref"
  rp_run group --ledger "$RP_LEDGER" --group 4
  rp_expect_fail "$RP_BASE^{tree}"
  rp_run group --ledger "$RP_LEDGER" --group 5
  rp_expect_fail "$RP_SECOND"
  rp_run group --ledger "$RP_LEDGER" --group 2 --tip "$RP_BASE"
  rp_expect_fail "$RP_FIRST"
  rp_run group --ledger "$RP_LEDGER" --group 6
  rp_expect_fail "$other"

  printf 'four\n' > "$RP_REPO/four.txt"
  rp_run group --ledger "$RP_LEDGER" --group 1
  rp_expect_fail "uncommitted"
  assert_eq progress.md "$(ls -A "$RP_REPO/.toolbox/thing")" "files beside the ledger"
}
