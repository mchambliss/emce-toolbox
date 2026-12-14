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
# Filled in only for a parallel plan or a stream's outline.
RP_STREAMS=contracts/streams.md

# rp_plugin: RP_PLUGIN, a copy of review-prep and the templates, beside fill
# files of two sections that hold @SPEC@, & and backslashes, and a habits.md
# that isn't the standard; sets RP_BIN to the copy.
rp_plugin() {
  local file
  RP_PLUGIN="$TEST_TMP/plugin"
  mkdir -p "$RP_PLUGIN/bin" "$RP_PLUGIN/contracts" "$RP_PLUGIN/harness" &&
    cp "$PLUGIN/bin/review-prep" "$RP_PLUGIN/bin/" && cp -R "$PLUGIN/templates" "$RP_PLUGIN/" || return 1
  for file in $RP_FILLS $RP_STREAMS; do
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
  RP_OUT=$(cd "${RP_CWD:-$RP_REPO}" && "${RP_BIN:-$PLUGIN/bin/review-prep}" "$@" 2>&1)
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
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/thing.md\`" "the spec's path"
  assert_not_contains "$RP_PROMPT" "wave 2" "a whole spec's prompt"
  assert_eq "" "$(git -C "$RP_REPO" status --porcelain)" "git status"

  printf 'stale\n' > "$RP_REPO/.toolbox/thing/spec/review-spec.md"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_not_contains "$RP_PROMPT" stale "a second run's prompt"
}

# --wave reviews a parallel plan's cut. A wave's outline is reviewed by its own path.
test_review_prep_wave_only_of_a_parallel_plan() {
  local serial=docs/specs/serial.md doc
  rp_setup || return 1
  printf 'Status: approved\n' > "$RP_REPO/$serial"
  rp_parallel_plan || return 1
  rp_outline "$RP_SPEC" || return 1
  rp_outline_at docs/build/outlines/serial-wave-2.md "$serial" || return 1
  for doc in "$serial" "$RP_OUTLINE" docs/build/outlines/serial-wave-2.md; do
    rp_run spec --doc "$doc" --wave 2
    assert_eq "fail --wave is for a parallel plan: review the wave's outline with --doc" "$RP_OUT" \
      "the fail line for $doc"
    assert_exit 1 "$RP_RC"
  done
  assert_no_file "$RP_REPO/.toolbox"
}

# A stream, or a session that builds where it designed, has its spec and then its
# branch reviewed in one tree. Both reviews' rounds start at outside-1.md, so a
# shared folder would let the branch review replace the spec review's files.
test_review_prep_spec_review_keeps_out_of_the_ledger_folder() {
  local spec_prompt
  rp_setup || return 1
  rp_run spec --doc "$RP_SPEC"
  assert_exit 0 "$RP_RC"
  spec_prompt=${RP_OUT#prompt=}
  rp_ledger 'Base: main' || return 1
  [ "${spec_prompt%/*}" != "${RP_LEDGER%/*}" ] ||
    _fail "the spec review's folder is the ledger's: ${RP_LEDGER%/*}"
}

# rp_scope: the prompt's Scope line.
rp_scope() {
  printf '%s\n' "$RP_PROMPT" | grep '^- Scope: '
}

# rp_spec_line: the prompt's Spec line.
rp_spec_line() {
  printf '%s\n' "$RP_PROMPT" | grep '^- Spec: '
}

# rp_parallel_plan: RP_SPEC as a committed parallel plan.
rp_parallel_plan() {
  printf 'Status: approved\n\n## Design\n\n## Parallel streams\n\n### Wave 1\n' > "$RP_REPO/$RP_SPEC"
  rp_commit "cut the spec into streams"
}

# rp_outline <spec path> [line...]: rp_outline_at for a stream's outline, whose
# path it sets RP_OUTLINE to.
rp_outline() {
  RP_OUTLINE=docs/build/outlines/wave-1-api.md
  rp_outline_at "$RP_OUTLINE" "$@"
}

# rp_outline_at <path> <spec path> [line...]: a committed outline of that spec,
# with those lines after its Spec line, or else Relies on: none.
rp_outline_at() {
  local outline=$1 spec=$2
  shift 2
  [ "$#" -gt 0 ] || set -- 'Relies on: none'
  mkdir -p "$RP_REPO/${outline%/*}" || return 1
  printf '%s\n' '# Outline: wave 1' "Spec: $spec" "$@" 'Status: draft' \
    'Where this outline and the spec differ, the spec governs.' '' '## Shape' > "$RP_REPO/$outline"
  rp_commit "add the outline"
}

test_review_prep_serial_spec_has_no_streams_contract() {
  rp_setup || return 1
  printf 'Status: approved\n\n## Streams\n\nParallel streams of events.\nSpec: docs/specs/none.md\n\n## Parallel streams of media\n' \
    > "$RP_REPO/$RP_SPEC"
  rp_commit "mention streams"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`" "$(rp_spec_line)" "the Spec line"
  assert_eq "- Scope: the whole spec" "$(rp_scope)" "the scope"
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/$RP_STREAMS")" "a serial spec's prompt"
}

test_review_prep_serial_spec_that_quotes_the_heading_in_code() {
  rp_setup || return 1
  printf 'Status: approved\n\n## Design\n\n```markdown\n## Parallel streams\n```\n\n## Build outline\n' \
    > "$RP_REPO/$RP_SPEC"
  rp_commit "quote the heading"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Scope: the whole spec" "$(rp_scope)" "the scope"
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/$RP_STREAMS")" "a serial spec's prompt"
}

test_review_prep_parallel_plan() {
  rp_setup || return 1
  rp_parallel_plan || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Scope: the whole spec, and the seam outlines its cut points at" "$(rp_scope)" "the scope"
  rp_holds "$PLUGIN" "parallel plan" "$RP_STREAMS" contracts/spec.md
  rp_run spec --doc "$RP_SPEC" --wave 2
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/spec/review-spec.md" || return
  assert_eq "- Scope: wave 2's cut and its seam outlines, against the rest of the spec" "$(rp_scope)" "the scope"
  rp_holds "$PLUGIN" "parallel wave" "$RP_STREAMS" contracts/spec.md
}

# A stream's outline is reviewed beside the approved outlines of its own wave,
# which its file's name gives.
test_review_prep_outline_of_a_stream() {
  local spec outline
  rp_setup 'my & spec' || return 1
  spec="$RP_REPO/$RP_SPEC"
  rp_parallel_plan || return 1
  rp_outline_at docs/build/outlines/wave-1-api.md "$RP_SPEC" || return 1
  rp_outline_at docs/build/outlines/wave-2-api.md "$RP_SPEC" || return 1
  for outline in wave-3-api api-outline; do
    rp_outline_at "docs/build/outlines/$outline.md" "$RP_SPEC" || return 1
    RP_CWD="$RP_REPO/sub" rp_run spec --doc "../docs/build/outlines/$outline.md"
    rp_expect "$RP_REPO/.toolbox/$outline/spec/review-spec.md" || return
    assert_eq "- Spec: \`$RP_REPO/docs/build/outlines/$outline.md\`, an outline, and \`$spec\`, the spec it builds on" \
      "$(rp_spec_line)" "the Spec line of $outline"
    rp_holds "$PLUGIN" "$outline" "$RP_STREAMS" contracts/spec.md
  done
  rp_run spec --doc docs/build/outlines/wave-3-api.md
  rp_expect "$RP_REPO/.toolbox/wave-3-api/spec/review-spec.md" || return
  assert_eq "- Scope: this outline, against the spec it builds on and the outlines of wave 3 approved beside it" \
    "$(rp_scope)" "the scope of a wave 3 outline"
  rp_run spec --doc docs/build/outlines/api-outline.md
  rp_expect "$RP_REPO/.toolbox/api-outline/spec/review-spec.md" || return
  assert_eq "- Scope: this outline, against the spec it builds on and the outlines approved beside it" \
    "$(rp_scope)" "the scope of an outline whose name gives no wave"
}

# One session's outline is reviewed against its spec alone, in its own folder.
test_review_prep_outline_of_one_session() {
  local outline=docs/build/outlines/thing-wave-2.md
  rp_setup || return 1
  rp_outline_at "$outline" "$RP_SPEC" || return 1
  rp_run spec --doc "$outline"
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$outline\`, an outline, and \`$RP_REPO/$RP_SPEC\`, the spec it builds on" \
    "$(rp_spec_line)" "the Spec line"
  assert_eq "- Scope: this outline, against the spec it builds on" "$(rp_scope)" "the scope"
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/$RP_STREAMS")" "the prompt"
  rp_holds "$PLUGIN" outline contracts/spec.md
}

# A spec review, and a code review of a main file, name its folder of parts,
# whatever the parts hold, and an empty folder too.
test_review_prep_main_file_with_its_parts() {
  local folder outline=docs/build/outlines/wave-1-api.md line
  rp_setup 'my & spec' || return 1
  folder="$RP_REPO/docs/specs/my & spec"
  line="- Spec: \`$RP_REPO/$RP_SPEC\`, with its parts in the folder \`$folder\`"
  mkdir "$folder" || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/my & spec/spec/review-spec.md" || return
  assert_eq "$line" "$(rp_spec_line)" "the Spec line with an empty folder"
  printf '\001 no heading\n' > "$folder/odd"
  rp_files "$folder" api.md || return 1
  rp_commit "add the parts" || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/my & spec/spec/review-spec.md" || return
  assert_eq "$line" "$(rp_spec_line)" "the Spec line of a spec review"
  rp_run branch --spec "$RP_SPEC" --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_eq "$line" "$(rp_spec_line)" "the Spec line of a branch review"
  rp_run tree --spec "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  assert_eq "$line" "$(rp_spec_line)" "the Spec line of a tree review"

  rp_parallel_plan || return 1
  rp_outline_at "$outline" "$RP_SPEC" || return 1
  rp_run spec --doc "$outline"
  rp_expect "$RP_REPO/.toolbox/wave-1-api/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$outline\`, an outline, and \`$RP_REPO/$RP_SPEC\`, the spec it builds on, with its parts in the folder \`$folder\`" \
    "$(rp_spec_line)" "the Spec line of an outline's review"
}

# A spec review of one session's main file names the draft outline of its next
# wave, and checks its Relies on list before anything builds from it. Code
# reviews of the main file leave outlines alone.
test_review_prep_spec_with_the_outline_of_its_next_wave() {
  local outline=docs/build/outlines/thing-wave-1.md part=docs/specs/thing/api.md
  rp_setup || return 1
  rp_files "$RP_REPO" "$part" || return 1
  rp_outline_at "$outline" "$RP_SPEC" 'Relies on:' "- $part" || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`, with its parts in the folder \`$RP_REPO/docs/specs/thing\`, and each draft outline that builds on it: \`$RP_REPO/$outline\`" \
    "$(rp_spec_line)" "the Spec line"
  assert_eq "- Scope: the whole spec, and the outline of its next wave" "$(rp_scope)" "the scope"
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/$RP_STREAMS")" "the prompt"

  rp_outline_at "$outline" "$RP_SPEC" 'Relies on:' "- $part" '' "- $part" || return 1
  rp_run spec --doc "$RP_SPEC"
  assert_eq "fail the Relies on list in $RP_REPO/$outline has a gap: keep its items together" "$RP_OUT" \
    "the fail line for a gap in the first wave's outline"
  assert_exit 1 "$RP_RC"
  rp_run branch --spec "$RP_SPEC" --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`, with its parts in the folder \`$RP_REPO/docs/specs/thing\`" \
    "$(rp_spec_line)" "the Spec line of a branch review"
}

# rp_left_alone <outline> <line...>: a committed outline in docs/build/outlines/
# that a spec review of RP_SPEC neither checks nor names.
rp_left_alone() {
  local outline=docs/build/outlines/$1
  shift
  mkdir -p "$RP_REPO/docs/build/outlines" && printf '%s\n' "$@" > "$RP_REPO/$outline" || return 1
  rp_commit "add $outline"
}

# Only draft outlines that build on the spec under review are checked: not
# another plan's, an approved one's, or one whose spec is gone.
test_review_prep_spec_leaves_other_outlines_alone() {
  rp_setup || return 1
  printf 'Status: approved\n' > "$RP_REPO/docs/specs/old.md"
  rp_left_alone wave-1-old.md '# Outline: old, wave 1' 'Spec: docs/specs/old.md' 'Status: draft' || return 1
  rp_left_alone thing-wave-1.md '# Outline: wave 1' "Spec: $RP_SPEC" 'Relies on:' '- docs/specs/thing/dropped.md' \
    'Status: approved 2026-12-14' '' '## Shape' '' 'Status: draft' || return 1
  rp_left_alone gone-wave-1.md '# Outline: wave 1' 'Spec: docs/specs/gone.md' 'Status: draft' || return 1
  rp_left_alone notes.md '# Notes' 'Status: draft' || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`" "$(rp_spec_line)" "the Spec line"
  assert_eq "- Scope: the whole spec" "$(rp_scope)" "the scope"
}

# A parallel plan's draft seam outlines are checked at the review of its cut, and
# named by the cut, not the prompt.
test_review_prep_parallel_plan_checks_its_seam_outlines() {
  local seam=docs/build/outlines/wave-2-seam.md
  rp_setup || return 1
  rp_parallel_plan || return 1
  rp_outline_at "$seam" "$RP_REPO/$RP_SPEC" || return 1
  rp_run spec --doc "$RP_SPEC" --wave 2
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/spec/review-spec.md" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`" "$(rp_spec_line)" "the Spec line"
  rp_outline_at "$seam" "$RP_SPEC" 'Relies on:' '- docs/specs/thing/gone.md' || return 1
  rp_run spec --doc "$RP_SPEC" --wave 2
  assert_eq "fail cannot read $RP_REPO/docs/specs/thing/gone.md" "$RP_OUT" "the fail line for the cut"
  assert_exit 1 "$RP_RC"
  rp_run spec --doc "$RP_SPEC"
  assert_eq "fail cannot read $RP_REPO/docs/specs/thing/gone.md" "$RP_OUT" "the fail line for the plan"
}

# The heading that makes a parallel plan counts only in the main file.
test_review_prep_parallel_streams_only_in_a_part() {
  rp_setup || return 1
  rp_files "$RP_REPO" docs/specs/thing/wave-1.md || return 1
  printf '## Parallel streams\n' > "$RP_REPO/docs/specs/thing/wave-1.md"
  rp_commit "the heading in a part"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  assert_eq "- Scope: the whole spec" "$(rp_scope)" "the scope"
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/$RP_STREAMS")" "the prompt"
}

# A code review of an outline names the files on its Relies on list, and no
# other part of the spec, whose paths may hold a space or a comma.
test_review_prep_branch_and_group_of_an_outline() {
  local line parts
  rp_groups || return 1
  parts="docs/specs/thing"
  rp_files "$RP_REPO" "$parts/a part.md" "$parts/x, y.md" "$parts/other.md" docs/build/outlines/seam.md || return 1
  rp_outline "$RP_SPEC" 'Relies on:' "- $parts/a part.md" "- $RP_REPO/$parts/x, y.md" \
    '- docs/build/outlines/seam.md' || return 1
  line="- Spec: \`$RP_REPO/$RP_OUTLINE\`, an outline, \`$RP_REPO/$RP_SPEC\`, the spec it builds on, and the files"
  line="$line it relies on: \`$RP_REPO/$parts/a part.md\`, \`$RP_REPO/$parts/x, y.md\`,"
  line="$line \`$RP_REPO/docs/build/outlines/seam.md\`. Read only these files of the spec."
  RP_SPEC=$RP_OUTLINE rp_ledger 'Base: main' "Group 1: from $RP_BASE"
  RP_CWD="$RP_REPO/sub" rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/wave-1-api/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_eq "$line" "$(rp_spec_line)" "the branch's Spec line from the ledger"
  RP_CWD="$RP_REPO/sub" rp_run group --ledger "$RP_LEDGER" --group 1
  rp_expect "$RP_REPO/.toolbox/wave-1-api/group-1/review-group.md" "$RP_BASE..$(rp_head)" || return
  assert_eq "$line" "$(rp_spec_line)" "the group's Spec line"
  rp_run branch --spec "$RP_OUTLINE" --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_eq "$line" "$(rp_spec_line)" "the branch's Spec line from --spec"
  rp_run tree --spec "$RP_OUTLINE"
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  assert_eq "$line" "$(rp_spec_line)" "the tree's Spec line"
  assert_not_contains "$RP_PROMPT" other.md "a tree prompt"

  rp_outline "$RP_SPEC" 'Relies on: none' || return 1
  rp_run group --ledger "$RP_LEDGER" --group 1
  rp_expect "$RP_REPO/.toolbox/wave-1-api/group-1/review-group.md" "$RP_BASE..$(rp_head)" || return
  assert_eq "- Spec: \`$RP_REPO/$RP_OUTLINE\`, an outline, and \`$RP_REPO/$RP_SPEC\`, the spec it builds on. Read only these files of the spec." \
    "$(rp_spec_line)" "the Spec line of an outline that relies on none"
}

# rp_outline_fails <message> <line...>: rp_reviews_fail for an outline with
# those lines after its Spec line.
rp_outline_fails() {
  local message=$1
  shift
  rp_outline "$RP_SPEC" "$@" && rp_reviews_fail "$message" "$*"
}

# rp_reviews_fail <message> <case>: asserts that each review of RP_OUTLINE fails
# with "fail <message>", where @OUTLINE@ is the outline's full path.
rp_reviews_fail() {
  local message=${1//@OUTLINE@/$RP_REPO/$RP_OUTLINE} args
  for args in "spec --doc ../$RP_OUTLINE" "branch --spec ../$RP_OUTLINE --base main" "tree --spec ../$RP_OUTLINE" \
    "branch --ledger $RP_LEDGER" "group --ledger $RP_LEDGER --group 1"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    RP_CWD="$RP_REPO/sub" rp_run $args
    assert_eq "fail $message" "$RP_OUT" "the fail line for $args, with [$2]"
    assert_exit 1 "$RP_RC"
  done
}

test_review_prep_outline_with_a_list_it_cannot_use() {
  local part=docs/specs/thing/api.md
  rp_groups || return 1
  rp_files "$RP_REPO" "$part" || return 1
  RP_OUTLINE=docs/build/outlines/wave-1-api.md
  RP_SPEC=$RP_OUTLINE rp_ledger 'Base: main' "Group 1: from $RP_BASE"
  rp_outline_fails 'no Relies on line in @OUTLINE@' ''
  rp_outline_fails 'the Relies on list in @OUTLINE@ is empty: write Relies on: none' 'Relies on:'
  rp_outline_fails 'the Relies on list in @OUTLINE@ has a gap: keep its items together' \
    'Relies on:' "- $part" '' "- $part"
  rp_outline_fails 'the Relies on line in @OUTLINE@ holds a path: list it below as - <path>' "Relies on: $part"
  rp_outline_fails 'the Relies on line in @OUTLINE@ says none, then lists items' 'Relies on: none' "- $part"
  rp_outline_fails 'the Relies on list in @OUTLINE@ has a line that isn'"'"'t - <path>' \
    'Relies on:' "- $part" "  - $part"
  rp_outline_fails 'the Relies on list in @OUTLINE@ has a line that isn'"'"'t - <path>' \
    'Relies on:' "- $part" "* $part"
  rp_outline_fails 'the Relies on list in @OUTLINE@ has a line that isn'"'"'t - <path>' \
    'Relies on:' "- $part" "-$part"
  rp_outline_fails "cannot read $RP_REPO/docs/specs/thing/gone.md" 'Relies on:' "- $part" '- docs/specs/thing/gone.md'
  rp_outline "$RP_SPEC" '' || return 1
  printf 'Relies on: none\n' >> "$RP_REPO/$RP_OUTLINE"
  rp_commit "list nothing before the first heading"
  rp_reviews_fail 'no Relies on line in @OUTLINE@' 'Relies on: after the first heading'
  assert_no_file "$RP_REPO/.toolbox/feat-x"
  assert_eq progress.md "$(ls -A "$RP_REPO/.toolbox/wave-1-api")" "files beside the ledger"
}

test_review_prep_outline_of_a_spec_it_cannot_read() {
  local args
  rp_groups || return 1
  rp_outline docs/specs/gone.md || return 1
  RP_SPEC=$RP_OUTLINE rp_ledger 'Base: main' "Group 1: from $RP_BASE"
  for args in "spec --doc ../$RP_OUTLINE" "branch --spec ../$RP_OUTLINE --base main" \
    "branch --ledger $RP_LEDGER" "group --ledger $RP_LEDGER --group 1"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    RP_CWD="$RP_REPO/sub" rp_run $args
    assert_eq "fail cannot read $RP_REPO/docs/specs/gone.md" "$RP_OUT" "the fail line for $args"
    assert_exit 1 "$RP_RC"
  done
  assert_no_file "$RP_REPO/.toolbox/feat-x"
  assert_eq progress.md "$(ls -A "$RP_REPO/.toolbox/wave-1-api")" "files beside the ledger"
}

test_review_prep_branch_reads_the_ledger() {
  rp_setup || return 1
  rp_ledger 'Part: groups 1 and 2' 'Base: main' 'Ruling: Base: other — why — none'
  RP_CWD="$RP_REPO/sub" rp_run branch --ledger ../.toolbox/thing/progress.md
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`git log $RP_MAIN..$(rp_head)\`" "the log command"
  assert_contains "$RP_PROMPT" "\`git diff $RP_MAIN..$(rp_head)\`" "the diff command"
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
  rp_expect "$RP_REPO/.toolbox/$folder/spec/review-spec.md"
  rp_ledger 'Base: main'
  out=$(cd "$RP_REPO" && "$PLUGIN/bin/build-status")
  assert_contains "$out" "Spec: docs/specs/$folder.md
Ledger: $RP_REPO/.toolbox/$folder/progress.md
" "build-status"
  rp_run branch --ledger "$RP_REPO/.toolbox/$folder/progress.md"
  rp_expect "$RP_REPO/.toolbox/$folder/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/$RP_SPEC\`" "the spec's path"
}

test_review_prep_fills_in_any_character() {
  local name='a&b|c\n $(id) @SCOPE@' part='group 1 & \1 @SPEC@'
  rp_setup "$name" || return 1
  rp_ledger 'Base: main'
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/$name/spec/review-spec.md" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/$name.md\`" "the spec's path"
  rp_run branch --ledger "$RP_LEDGER" --part "$part"
  rp_expect "$RP_REPO/.toolbox/$name/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_contains "$RP_PROMPT" "\`$RP_LEDGER\`" "the ledger's path"
  assert_contains "$RP_PROMPT" "$part" "the part"
  rp_run tree --spec "$RP_SPEC" --part "$part"
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/$name.md\`" "the spec's path in a tree prompt"
  assert_contains "$RP_PROMPT" "$part" "the part in a tree prompt"
}

test_review_prep_failures_change_nothing() {
  local args
  rp_setup || return 1
  for args in "" "other" "spec" "spec --doc" "spec --doc $RP_SPEC --wave" "spec --doc $RP_SPEC --wave ../x" \
    "spec --base main" "branch --base main --wave 1" "tree --ledger $RP_SPEC" "tree --doc $RP_SPEC" \
    "tree --wave 1" "tree --group 1" "tree --tip HEAD" "tree --base"; do
    # shellcheck disable=SC2086 # each case is split into its arguments
    rp_run $args
    rp_expect_fail "usage: review-prep "
    assert_contains "$RP_OUT" "tree [--base <ref>] [--spec <spec>] [--part <text>]" "the usage line for $args"
  done
  rp_run spec --doc docs/specs/none.md
  rp_expect_fail "docs/specs/none.md"
  rp_run branch --ledger none/progress.md
  rp_expect_fail "none/progress.md"
  rp_run branch --base main --spec docs/specs/none.md
  rp_expect_fail "docs/specs/none.md"
  rp_run branch --base no-such-ref
  rp_expect_fail "no-such-ref"
  rp_run tree --spec docs/specs/none.md
  rp_expect_fail "docs/specs/none.md"
  rp_run tree --base no-such-ref
  assert_eq "fail no common commit of no-such-ref and HEAD" "$RP_OUT" "the fail line for a tree review"
  assert_exit 1 "$RP_RC"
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
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$PLUGIN" spec $RP_FILLS
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$RP_SECOND" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$PLUGIN" branch $RP_BRANCH_FILLS
  assert_not_contains "$RP_PROMPT" "$(cat "$PLUGIN/contracts/spec.md")" "the branch prompt"
  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect "$RP_REPO/.toolbox/thing/group-2/review-group.md" "$RP_FIRST..$RP_SECOND" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$PLUGIN" group $RP_BRANCH_FILLS
  rp_parallel_plan || return 1
  rp_run spec --doc "$RP_SPEC" --wave 2
  rp_expect "$RP_REPO/.toolbox/thing-wave-2/spec/review-spec.md" || return
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$PLUGIN" wave $RP_FILLS
}

test_review_prep_fills_in_each_file_as_written() {
  local file
  rp_setup || return 1
  rp_plugin || return 1
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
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
  local file args outline=docs/build/outlines/thing-wave-2.md
  rp_groups || return 1
  rp_outline_at "$outline" "$RP_SPEC" || return 1
  for file in $RP_FILLS; do
    rp_plugin || return 1
    rm "$RP_PLUGIN/$file"
    for args in "spec --doc $RP_SPEC" "spec --doc $outline" "branch --ledger $RP_LEDGER" \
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

test_review_prep_streams_contract_as_written_or_missing() {
  local serial=docs/specs/serial.md
  rp_setup || return 1
  rp_plugin || return 1
  rp_parallel_plan || return 1
  rp_outline "$RP_SPEC" || return 1
  printf 'Status: approved\n' > "$RP_REPO/$serial"
  rp_commit "add a serial spec"
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$RP_REPO/.toolbox/thing/spec/review-spec.md" || return
  rp_holds "$RP_PLUGIN" "parallel plan" "$RP_STREAMS"
  rp_run spec --doc "$RP_OUTLINE"
  rp_expect "$RP_REPO/.toolbox/wave-1-api/spec/review-spec.md" || return
  rp_holds "$RP_PLUGIN" outline "$RP_STREAMS"
  rm "$RP_PLUGIN/$RP_STREAMS"
  rp_run spec --doc "$serial"
  rp_expect "$RP_REPO/.toolbox/serial/spec/review-spec.md"
  rp_run spec --doc "$RP_SPEC" --wave 2
  assert_eq "fail cannot read $RP_PLUGIN/$RP_STREAMS" "$RP_OUT" "the fail line for a parallel plan"
  assert_exit 1 "$RP_RC"
  rm -r "$RP_REPO/.toolbox/wave-1-api"
  rp_run spec --doc "$RP_OUTLINE"
  assert_eq "fail cannot read $RP_PLUGIN/$RP_STREAMS" "$RP_OUT" "the fail line for a stream's outline"
  assert_no_file "$RP_REPO/.toolbox/thing-wave-2"
  assert_no_file "$RP_REPO/.toolbox/wave-1-api"
  rp_outline_at docs/build/outlines/serial-wave-2.md "$serial" || return 1
  rp_run spec --doc docs/build/outlines/serial-wave-2.md
  rp_expect "$RP_REPO/.toolbox/serial-wave-2/spec/review-spec.md"
}

test_review_prep_branch_without_the_form_of_a_spec() {
  rp_groups || return 1
  rp_plugin || return 1
  rm "$RP_PLUGIN/contracts/spec.md"
  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$RP_REPO/.toolbox/thing/review-branch.md" "$RP_MAIN..$RP_SECOND"
  rp_run group --ledger "$RP_LEDGER" --group 1
  rp_expect "$RP_REPO/.toolbox/thing/group-1/review-group.md" "$RP_BASE..$RP_SECOND"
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
  rp_expect "$RP_REPO/.toolbox/thing/group-1/review-group.md" "$RP_BASE..$RP_FIRST" || return
  assert_contains "$RP_PROMPT" "\`$RP_BASE..$RP_FIRST\`" "the commits"
  assert_contains "$RP_PROMPT" "\`git log $RP_BASE..$RP_FIRST\`" "the log command"
  assert_contains "$RP_PROMPT" "\`git diff $RP_BASE..$RP_FIRST\`" "the diff command"
  assert_contains "$RP_PROMPT" "\`$RP_REPO/docs/specs/thing.md\`" "the spec's path"
  assert_contains "$RP_PROMPT" ": group 1
" "the part"
  assert_not_contains "$RP_PROMPT" "all of it" "the ledger's part"
  assert_contains "$RP_PROMPT" "\`$RP_LEDGER\`" "the ledger's path"
  assert_contains "$RP_PROMPT" "$(cat "$PLUGIN/contracts/standard.md")" "the standard in the group prompt"

  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect "$RP_REPO/.toolbox/thing/group-2/review-group.md" "$RP_FIRST..$RP_SECOND" || return
  assert_contains "$RP_PROMPT" ": group 2
" "the part"
}

# rp_files <folder> <file...>: writes each file, which holds its own name.
rp_files() {
  local folder=$1 file
  shift
  for file in "$@"; do
    mkdir -p "$(dirname -- "$folder/$file")" && printf '%s\n' "$file" > "$folder/$file" || return 1
  done
}

# rp_listing <folder>: the files in it and below it, one per line.
rp_listing() {
  (cd "$1" && find . -type f | sed 's#^\./##' | LC_ALL=C sort)
}

# The own reviewer writes own-<round>.md beside its prompt and never writes over
# a report. So a prompt clears the reports an earlier review left in its folder,
# and only those: a group reviewed at the same time keeps its own.
test_review_prep_clears_earlier_own_reports_beside_its_prompt() {
  local folder ledger
  rp_groups || return 1
  folder=${RP_LEDGER%/*}
  ledger=$(cat "$RP_LEDGER")
  rp_files "$folder" own-1.md own-2.md outside-1.md outside-2.md review-2.md own-1.txt my-own-1.md \
    group-1/own-1.md group-2/own-1.md spec/own-1.md || return 1
  printf 'four\n' > "$RP_REPO/four.txt"
  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect_fail "uncommitted"
  assert_file "$folder/group-2/own-1.md"
  rm "$RP_REPO/four.txt"

  rp_run branch --ledger "$RP_LEDGER"
  rp_expect "$folder/review-branch.md" "$RP_MAIN..$RP_SECOND" || return
  assert_eq "$(printf '%s\n' group-1/own-1.md group-2/own-1.md my-own-1.md outside-1.md outside-2.md own-1.txt \
    progress.md review-2.md review-branch.md spec/own-1.md)" "$(rp_listing "$folder")" "files after a branch review"
  assert_eq "$ledger" "$(cat "$RP_LEDGER")" "the ledger"
  assert_eq outside-1.md "$(cat "$folder/outside-1.md")" "the outside reviewer's report"

  rp_run group --ledger "$RP_LEDGER" --group 2
  rp_expect "$folder/group-2/review-group.md" "$RP_FIRST..$RP_SECOND" || return
  rp_run spec --doc "$RP_SPEC"
  rp_expect "$folder/spec/review-spec.md" || return
  assert_eq "$(printf '%s\n' group-1/own-1.md group-2/review-group.md my-own-1.md outside-1.md outside-2.md \
    own-1.txt progress.md review-2.md review-branch.md spec/review-spec.md)" "$(rp_listing "$folder")" \
    "files after a group and a spec review"

  rp_files "$RP_REPO/.toolbox/feat-x" own-1.md tree/own-1.md tree/own-3.md || return 1
  rp_run tree
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  assert_eq "$(printf '%s\n' own-1.md tree/review-tree.md)" "$(rp_listing "$RP_REPO/.toolbox/feat-x")" \
    "files after a tree review"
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

# rp_tree_view <commit> <case>: asserts RP_PROMPT gives each command of a tree
# review's view from that commit.
rp_tree_view() {
  local command
  for command in "git log $1..HEAD" "git diff $1" "git status --short --untracked-files=all"; do
    assert_contains "$RP_PROMPT" "\`$command\`" "$command in the view $2"
  done
}

test_review_prep_tree_of_the_whole_project() {
  rp_setup || return 1
  git -C "$RP_REPO" checkout -q -b claude/x || return 1
  printf 'new\n' > "$RP_REPO/sub/new.txt"
  RP_CWD="$RP_REPO/sub" rp_run tree
  rp_expect "$RP_REPO/.toolbox/claude-x/tree/review-tree.md" || return
  assert_contains "$RP_PROMPT" "\`git ls-files --cached --others --exclude-standard\`" "the view"
  assert_contains "$(rp_spec_line)" "- Spec: none" "the Spec line"
  assert_contains "$RP_PROMPT" "- Ledger: none
" "the Ledger line"
  # shellcheck disable=SC2086 # one file per word
  rp_holds "$PLUGIN" tree $RP_BRANCH_FILLS
  assert_eq "?? sub/new.txt" "$(git -C "$RP_REPO" status --porcelain --untracked-files=all)" "git status"
  assert_eq "$(printf '.gitignore\nclaude-x')" "$(LC_ALL=C ls -A "$RP_REPO/.toolbox")" "files in .toolbox"

  git -C "$RP_REPO" checkout -q --detach
  rp_run tree
  rp_expect "$RP_REPO/.toolbox/detached/tree/review-tree.md"
}

test_review_prep_tree_of_a_project_with_no_commits() {
  RP_REPO="$TEST_TMP/unborn"
  git init -q -b main "$RP_REPO" || return 1
  printf 'one\n' > "$RP_REPO/one.txt"
  rp_run tree
  rp_expect "$RP_REPO/.toolbox/main/tree/review-tree.md"
}

test_review_prep_tree_with_a_base_takes_each_kind_of_change() {
  local change head
  for change in "a new file" "a new file in a new folder" "a staged change" "a deleted file"; do
    rp_setup || return 1
    case "$change" in
      "a new file") printf 'new\n' > "$RP_REPO/new.txt" ;;
      "a new file in a new folder") mkdir -p "$RP_REPO/new/deeper" && printf 'new\n' > "$RP_REPO/new/deeper/f.txt" ;;
      "a staged change") printf 'changed\n' > "$RP_REPO/one.txt" && git -C "$RP_REPO" add one.txt ;;
      "a deleted file") rm "$RP_REPO/one.txt" ;;
    esac
    head=$(rp_head)
    rp_run tree --base HEAD
    rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
    rp_tree_view "$head" "with $change"
  done
}

test_review_prep_tree_with_a_base_from_a_subfolder_that_hides_new_files() {
  rp_setup || return 1
  git -C "$RP_REPO" config status.showUntrackedFiles no
  printf 'new\n' > "$RP_REPO/top.txt"
  RP_CWD="$RP_REPO/sub" rp_run tree --base HEAD
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md"
}

test_review_prep_tree_with_a_base_from_a_subfolder_with_relative_diffs() {
  rp_setup || return 1
  git -C "$RP_REPO" config diff.relative true
  printf 'changed\n' > "$RP_REPO/one.txt"
  RP_CWD="$RP_REPO/sub" rp_run tree --base HEAD
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md"
}

test_review_prep_tree_with_a_base_that_moved() {
  local moved
  rp_setup || return 1
  git -C "$RP_REPO" checkout -q main
  printf 'two\n' > "$RP_REPO/two.txt"
  rp_commit "add two"
  moved=$(rp_head)
  git -C "$RP_REPO" checkout -q feat/x
  rp_run tree --base main --spec "$RP_SPEC" --part 'group 2'
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  assert_contains "$(rp_scope)" "\`$RP_MAIN\`" "the scope"
  rp_tree_view "$RP_MAIN" "from the merge base"
  assert_not_contains "$RP_PROMPT" "$moved" "the prompt"
  assert_eq "- Spec: \`$RP_REPO/$RP_SPEC\`" "$(rp_spec_line)" "the Spec line"
  assert_contains "$RP_PROMPT" "- Part of the spec built here: group 2
" "the part"
}

test_review_prep_tree_with_nothing_changed() {
  rp_setup || return 1
  printf '*.log\n' > "$RP_REPO/.gitignore"
  rp_commit "ignore logs"
  printf 'log\n' > "$RP_REPO/sub/run.log"
  rp_run tree --base HEAD
  assert_eq "fail nothing changed since HEAD" "$RP_OUT" "the fail line"
  assert_exit 1 "$RP_RC"
  assert_no_file "$RP_REPO/.toolbox"
}

test_review_prep_tree_with_a_base_of_another_history() {
  rp_setup || return 1
  git -C "$RP_REPO" checkout -q --orphan alone
  rp_commit "start again"
  git -C "$RP_REPO" checkout -q feat/x
  printf 'new\n' > "$RP_REPO/new.txt"
  rp_run tree --base alone
  assert_eq "fail no common commit of alone and HEAD" "$RP_OUT" "the fail line"
  assert_exit 1 "$RP_RC"
  assert_no_file "$RP_REPO/.toolbox"
}

test_review_prep_tree_and_branch_keep_their_own_prompts() {
  local branch tree
  rp_setup || return 1
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  branch=$RP_PROMPT
  rp_run tree --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/tree/review-tree.md" || return
  tree=$RP_PROMPT
  assert_eq "$branch" "$(cat "$RP_REPO/.toolbox/feat-x/review-branch.md")" "the branch prompt"
  rp_run branch --base main
  rp_expect "$RP_REPO/.toolbox/feat-x/review-branch.md" "$RP_MAIN..$(rp_head)" || return
  assert_eq "$tree" "$(cat "$RP_REPO/.toolbox/feat-x/tree/review-tree.md")" "the tree prompt"
}
