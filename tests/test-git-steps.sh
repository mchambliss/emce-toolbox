# Tests that run the git commands written in skills/build/SKILL.md,
# steps/full-check.md, steps/landing.md, steps/parallel.md and
# templates/coordination.md, to show that they lose no work,
# and the review commands written in steps/review.md, steps/codex.md, steps/gemini.md,
# skills/build/SKILL.md, steps/parallel.md and templates/coordination.md.
# Sourced by tests/emce-toolbox.test.sh.

# gs_use <plugin>: the plugin whose text the test runs.
gs_use() {
  GS_PLUGIN=$1
  GS_BUILD="$1/skills/build/SKILL.md"
  GS_FULL_CHECK="$1/steps/full-check.md"
  GS_LEDGER_CONTRACT="$1/contracts/ledger.md"
  GS_LANDING="$1/steps/landing.md"
  GS_REVIEW="$1/steps/review.md"
  GS_CODEX="$1/steps/codex.md"
  GS_PARALLEL="$1/steps/parallel.md"
  GS_COORDINATION="$1/templates/coordination.md"
}

# Claude Code's plugin, unless a test says otherwise. GS_CD is what starts each
# command that runs in the worktree, GS_BIN what starts a script's name in a
# command, GS_EDITOR is the GIT_EDITOR that the harness sets, if any, and GS_GIVEN
# starts the name of the branch that it gives a stream. A harness that gives none
# starts a stream's worktree on a detached HEAD. GS_STAYS
# is set when the session stays in the main checkout, and GS_WORKDIR when each
# command runs in the folder that its step names, the worktree unless it says
# `<main checkout>`. GS_ARCHIVE is the harness's call that archives a stream.
gs_use "$PLUGIN"
GS_CD=""
GS_BIN=""
GS_WORKTREES=.claude/worktrees
GS_REVIEWER=agy
GS_EDITOR=true
GS_GIVEN=claude/
GS_STAYS=""
GS_WORKDIR=""
GS_ARCHIVE=archive_session

# gs_owners_work: when the session stays in the main checkout, the owner's work
# there is as it was.
gs_owners_work() {
  [ -z "${GS_OWNED:-}" ] || assert_eq "mine
mine
 M README.md
?? owners" "$(cd "$GS_REPO" && cat README.md owners && git status --short --untracked-files=normal -- README.md owners)" "the owner's work"
}

# gs_antigravity <test>: that test, of Antigravity's plugin. Its session stays in
# the main checkout, where the owner has uncommitted work that it must not touch.
gs_antigravity() {
  gs_use "$ANTIGRAVITY"
  GS_CD='cd "<worktree>" && '
  GS_WORKTREES=.worktrees
  GS_REVIEWER=claude
  GS_EDITOR=false
  GS_GIVEN=subagent-
  GS_STAYS=yes
  GS_ARCHIVE=manage_subagents
  "$1" || return
  gs_owners_work
}

# gs_codex <test>: that test, of Codex's plugin, which runs each script by its
# path, here one with a space and an &, and sets no GIT_EDITOR. Its session stays
# in the main checkout, where the owner has uncommitted work that it must not
# touch, and runs each command in the folder that its step names. A stream works
# in its own worktree.
gs_codex() {
  local plugin="$TEST_TMP/x & y/codex plugin"
  mkdir -p "${plugin%/*}" && cp -R "$CODEX" "$plugin" || return 1
  gs_use "$plugin"
  GS_CD=""
  GS_BIN='<plugin>/bin/'
  GS_WORKTREES=.worktrees
  GS_REVIEWER=claude
  GS_EDITOR=""
  GS_GIVEN=""
  GS_STAYS=yes
  GS_WORKDIR=yes
  GS_ARCHIVE=set_thread_archived
  "$1" || return
  gs_owners_work
}

# gs_named <script>: how the text names the script in a command.
gs_named() {
  printf '%s%s' "$GS_BIN" "$1"
}

# gs_commands <file> <from> <to>: the lines of every bash block between the first
# line that holds <from> and the next that holds <to>, without their indent.
gs_commands() {
  awk -v from="$2" -v to="$3" '
    !on { on = index($0, from); next }
    index($0, to) { exit }
    /^ *```/ { code = !code && /```bash$/; next }
    code { sub(/^ +/, ""); print }' "$1"
}

# gs_command <file> <start>: the only line of a bash block that starts so.
gs_command() {
  local found
  found=$(gs_commands "$1" '# ' 'no line holds this' | awk -v start="$2" 'index($0, start) == 1')
  case "$found" in
    '' | *$'\n'*) _fail "${1##*/}: not exactly one command starts [$2]: [$found]" >&2; return 1 ;;
  esac
  printf '%s\n' "$found"
}

# gs_run <folder> <commands> [<placeholder> <value>]...: runs the commands there,
# one shell each as an agent would, up to the first that fails, with <plugin>
# filled in, quoted when its path needs it. An editor that a harness doesn't set
# fails. Sets GS_OUT and GS_RC.
gs_run() {
  local dir="$1" commands="$2" plugin=$GS_PLUGIN line out
  shift 2
  GS_OUT="" GS_RC=0
  [ -n "$commands" ] || { _fail "no commands to run"; return 1; }
  shopt -u patsub_replacement 2> /dev/null
  case $plugin in *[!A-Za-z0-9._/-]*) plugin="\"$plugin\"" ;; esac
  commands=${commands//"<plugin>"/$plugin}
  while [ "$#" -gt 0 ]; do
    commands=${commands//"<$1>"/$2}
    shift 2
  done
  while IFS= read -r line; do
    if printf '%s\n' "$line" | grep -qE '<[a-z ]+>'; then
      _fail "a placeholder is left in [$line]"
      return 1
    fi
    if [ -n "$GS_EDITOR" ]; then
      out=$(cd "$dir" && GIT_EDITOR="$GS_EDITOR" bash -c "$line" 2>&1 < /dev/null) || GS_RC=$?
    else
      out=$(cd "$dir" && env -u GIT_EDITOR VISUAL=false EDITOR=false bash -c "$line" 2>&1 < /dev/null) || GS_RC=$?
    fi
    GS_OUT+=$out$'\n'
    [ "$GS_RC" -eq 0 ] || return 0
  done <<< "$commands"
}

# gs_stream_work <worktree> <commands> [<placeholder> <value>]...: runs commands
# for that worktree, from the main checkout when the harness has them start with
# GS_CD.
gs_stream_work() {
  local tree=$1 dir=$1
  shift
  [ -z "$GS_CD" ] || dir=$GS_REPO
  gs_run "$dir" "$@" worktree "$tree"
}

# gs_work <commands> [<placeholder> <value>]...: runs commands for the build's
# worktree, from the folder that the session is in.
gs_work() {
  gs_stream_work "$GS_TREE" "$@"
}

# gs_step_lines <file>: each of its lines, after "main" and a tab when its step
# says to run in `<main checkout>`, or else after "tree" and a tab. A step starts
# at a numbered or bold line, or a heading, outside a code block.
gs_step_lines() {
  perl -ne '
    sub step {
      (my $said = join "", @step) =~ s/\s+/ /g;
      my $where = index($said, "in `<main checkout>`") < 0 ? "tree" : "main";
      print "$where\t$_" for @step;
      @step = ();
    }
    $code = !$code if /^ *```/;
    step() if !$code && /^([0-9]+\. |\*\*|#)/;
    push @step, $_;
    END { step() }' "$1"
}

# gs_located <file> <from> <to>: gs_commands, each after where its step runs and
# a tab, as gs_step_lines gives it.
gs_located() {
  gs_step_lines "$1" | awk -v from="$2" -v to="$3" '
    { where = substr($0, 1, 4); line = substr($0, 6) }
    !on { on = index(line, from); next }
    index(line, to) { exit }
    line ~ /^ *```/ { code = !code && line ~ /```bash$/; next }
    code { sub(/^ +/, "", line); print where "\t" line }'
}

# gs_steps <file> <from> <to> <worktree> [<placeholder> <value>]...: the commands
# between the two lines, for that worktree, from the folder that the session is
# in, or else each in the folder that its step names. Sets GS_OUT and GS_RC.
gs_steps() {
  local file=$1 from=$2 to=$3 tree=$4 lines where line out=""
  shift 4
  if [ -z "$GS_WORKDIR" ]; then
    gs_stream_work "$tree" "$(gs_commands "$file" "$from" "$to")" "$@"
    return
  fi
  lines=$(gs_located "$file" "$from" "$to")
  [ -n "$lines" ] || { _fail "no commands between [$from] and [$to]"; return 1; }
  while IFS=$'\t' read -r where line; do
    if [ "$where" = main ]; then
      gs_run "$GS_REPO" "$line" "$@" worktree "$tree"
    else
      gs_run "$tree" "$line" "$@" worktree "$tree"
    fi
    out+=$GS_OUT
    [ "$GS_RC" -eq 0 ] || break
  done <<< "$lines"
  GS_OUT=$out
}

gs_commit() {
  git -C "$1" add -A && git -C "$1" commit -q -m "$2"
}

# gs_repo: a repository in a folder whose name holds a space, with the spec and
# the code committed on main. Sets GS_REPO. When the session stays in the main
# checkout, the owner's work there is an edit and a new file, and GS_OWNED is set.
gs_repo() {
  export GIT_CONFIG_GLOBAL=/dev/null
  GS_REPO=$(new_repo "$TEST_TMP/a b") || return 1
  mkdir -p "$GS_REPO/docs/specs"
  printf '# Thing\n' > "$GS_REPO/docs/specs/thing.md"
  printf 'one\ntwo\nthree\n' > "$GS_REPO/shared"
  gs_commit "$GS_REPO" "The spec and the code" || return 1
  [ -n "$GS_STAYS" ] || return 0
  GS_OWNED=yes
  printf 'mine\n' | tee "$GS_REPO/README.md" > "$GS_REPO/owners"
}

# gs_ignore: the build skill's command that has git ignore its worktrees.
gs_ignore() {
  gs_commands "$GS_BUILD" "doesn't ignore the folder yet" 'Then create it'
}

# gs_start: gs_repo, and a worktree of it with a ledger, made as the build skill
# and the ledger contract say. Sets GS_TREE and GS_LEDGER too.
gs_start() {
  gs_repo || return 1
  GS_TREE="$GS_REPO/$GS_WORKTREES/thing"
  gs_run "$GS_REPO" "$(gs_ignore)
$(gs_command "$GS_BUILD" 'git worktree add')" name thing
  assert_exit 0 "$GS_RC" || { printf '%s\n' "$GS_OUT"; return 1; }
  gs_start_ledger
  assert_eq "" "$(git -C "$GS_TREE" status --short)" "status with a new ledger, which a stash would take"
}

# gs_start_ledger [<base> [<name>]]: the ledger's folder, made as the build skill
# says, and the ledger of the build of that name, thing unless given, with no
# Finished line. Sets GS_LEDGER.
gs_start_ledger() {
  local name=${2:-thing}
  gs_work "$(gs_command "$GS_BUILD" "${GS_CD}mkdir -p \".toolbox/")" name "$name"
  GS_LEDGER=$(awk '/^## The ledger/ { on = 1 } on' "$GS_LEDGER_CONTRACT" | sed -n 's/^`\(\.toolbox\/[^`]*\)`.*/\1/p')
  GS_LEDGER="$GS_TREE/${GS_LEDGER//<name>/$name}"
  gs_ledger "${1:-}" | grep -v '^Finished' > "$GS_LEDGER"
}

# gs_ledger [<base>]: the ledger contract's lines, filled in where a script reads
# them. The base is main unless given.
gs_ledger() {
  awk '/^## The ledger/ { on = 1 } on && /^```/ { if (code) exit; code = 1; next } code' "$GS_LEDGER_CONTRACT" |
    sed -e 's|<spec path>|docs/specs/thing.md|' -e 's|<the groups this build covers>|groups 1 and 2|' \
      -e "s|<the branch this one started from>|${1:-main}|"
}

# gs_move_base: commits a file to main, and none of the owner's work.
gs_move_base() {
  printf 'moved\n' > "$GS_REPO/moved" && git -C "$GS_REPO" add moved &&
    git -C "$GS_REPO" commit -q -m "Meanwhile" -- moved
}

gs_set_aside() {
  gs_work "$(gs_commands "$GS_BUILD" '## Set a task aside' '## Finish')" id 1.2 commits "$1"
}

# The merge's steps before the session leaves the worktree.
gs_land_in_worktree() {
  gs_steps "$GS_LANDING" '## Merge' '4. Check that' "$GS_TREE" base main
}

# gs_landing_step <from> <to> [<folder>]: the commands between the two lines, from
# the folder that the session is in, the main checkout unless given. The branch is
# thing unless GS_BRANCH names another.
gs_landing_step() {
  local branch=${GS_BRANCH:-thing}
  if [ -n "$GS_WORKDIR" ]; then
    gs_steps "$GS_LANDING" "$1" "$2" "$GS_TREE" 'main checkout' "$GS_REPO" branch "$branch"
    return
  fi
  gs_run "${3:-$GS_REPO}" "$(gs_commands "$GS_LANDING" "$1" "$2")" \
    'main checkout' "$GS_REPO" branch "$branch" worktree "$GS_TREE"
}

# gs_merge [<folder> [<base>]]: the check and the merge, from the folder the
# session is in. The base is main unless given. GS_RC is 99 when the check says to
# ask.
gs_merge() {
  gs_landing_step '4. Check that' '5. Merge' "${1:-}"
  [ "$GS_OUT" = "${2:-main}"$'\n' ] || { GS_RC=99; return 0; }
  gs_landing_step '5. Merge' '6. Only when' "${1:-}"
}

gs_remove() {
  gs_landing_step '6. Only when' '**When git refuses**'
}

gs_land_in_main() {
  gs_merge
  [ "$GS_RC" -ne 0 ] || gs_remove
}

# gs_refused <why>: git refused a step, and the worktree and the branch are there.
gs_refused() {
  [ "$GS_RC" -ne 0 ] || _fail "$1: git didn't refuse"
  assert_file "$GS_LEDGER"
  git -C "$GS_REPO" rev-parse -q --verify refs/heads/thing > /dev/null || _fail "$1: the branch is gone"
}

# gs_other_build: another build's worktree, with a stash for a task of the same
# number. Sets GS_OTHER.
gs_other_build() {
  GS_OTHER="$GS_REPO/$GS_WORKTREES/other"
  git -C "$GS_REPO" worktree add -q -b other "$GS_OTHER" || return 1
  printf 'not ours\n' > "$GS_OTHER/theirs"
  git -C "$GS_OTHER" stash push -q --include-untracked -m "set aside: Task 1.2"
}

test_worktree_starts_from_the_local_commit_and_is_ignored() {
  local check
  export GIT_CONFIG_GLOBAL=/dev/null
  GS_REPO=$(new_repo) || return 1
  check=$(gs_command "$GS_BUILD" 'git check-ignore') || return 1
  printf 'mine' > "$GS_REPO/.git/info/exclude"
  printf 'x\n' > "$GS_REPO/mine"
  gs_run "$GS_REPO" "$check" name thing
  assert_eq $'\n' "$GS_OUT" "check-ignore before"
  gs_run "$GS_REPO" "$(gs_ignore)"
  gs_run "$GS_REPO" "$check" name thing
  assert_contains "$GS_OUT" "$GS_WORKTREES/thing" "check-ignore after"
  gs_run "$GS_REPO" "$(gs_command "$GS_BUILD" 'git worktree add')" name thing
  assert_eq "$(git -C "$GS_REPO" rev-parse main)" \
    "$(git -C "$GS_REPO/$GS_WORKTREES/thing" rev-parse thing)" "where the branch starts"
  assert_eq "" "$(git -C "$GS_REPO" status --short)" "the main checkout's status"
}

# Codex ignores its worktrees from inside their folder, since its sandbox can't
# write in .git.
test_codex_ignoring_worktrees_keeps_other_lines() {
  local check
  gs_use "$CODEX"
  export GIT_CONFIG_GLOBAL=/dev/null
  GS_REPO=$(new_repo) || return 1
  check=$(gs_command "$GS_BUILD" 'git check-ignore') || return 1
  mkdir "$GS_REPO/.worktrees" && printf 'old\nnotes' > "$GS_REPO/.worktrees/.gitignore"
  gs_run "$GS_REPO" "$(gs_ignore)"
  assert_exit 0 "$GS_RC"
  assert_eq $'old\nnotes\n*' "$(cat "$GS_REPO/.worktrees/.gitignore")" "the lines that were there, and the new one"
  gs_run "$GS_REPO" "$check" name thing
  assert_contains "$GS_OUT" ".worktrees/thing" "check-ignore after"
  assert_eq "" "$(git -C "$GS_REPO" status --short --untracked-files=normal)" "the main checkout's status"
}

test_worktree_never_replaces_a_branch() {
  local before
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  before=$(git -C "$GS_REPO" rev-parse thing)
  git -C "$GS_REPO" worktree remove "$GS_TREE"
  gs_run "$GS_REPO" "$(gs_command "$GS_BUILD" 'git worktree add')" name thing
  [ "$GS_RC" -ne 0 ] || _fail "git didn't refuse"
  assert_eq "$before" "$(git -C "$GS_REPO" rev-parse thing)" "the earlier build's branch"
}

# The full check runs in the worktree, and its log leaves nothing for git to show.
test_full_check_runs_in_the_worktree() {
  gs_start || return 1
  gs_work "$(gs_commands "$GS_FULL_CHECK" '1. Send its output' '2. Sort')" 'full check' pwd
  assert_exit 0 "$GS_RC"
  assert_eq "$GS_TREE" "$(cat "$GS_TREE/.toolbox/checks.log")" "where the full check ran"
  assert_eq "" "$(git -C "$GS_TREE" status --short --untracked-files=normal)" "the worktree's status with the log"
}

# A failure that isn't the work's runs again on the commit the work started from,
# even after the base moved, in a worktree that leaves the build's as it was and
# goes, with whatever its run left there.
test_failure_runs_where_the_work_started() {
  local start tip
  gs_start || return 1
  start=$(git -C "$GS_REPO" rev-parse main)
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  tip=$(git -C "$GS_TREE" rev-parse HEAD)
  gs_move_base || return 1
  gs_work "$(gs_command "$GS_FULL_CHECK" "${GS_CD}git merge-base")" base main
  assert_eq "$start"$'\n' "$GS_OUT" "the commit the work started from"
  gs_work "$(gs_command "$GS_FULL_CHECK" "${GS_CD}git worktree add")" commit "$start"
  assert_exit 0 "$GS_RC"
  assert_eq "$start" "$(git -C "$GS_TREE/.toolbox/base" rev-parse HEAD)" "the commit the check runs on"
  [ ! -e "$GS_TREE/.toolbox/base/built" ] || _fail "the work is where the check runs"
  assert_eq "" "$(git -C "$GS_TREE" status --short --untracked-files=normal)" "the build's worktree with the other"
  printf 'left\n' > "$GS_TREE/.toolbox/base/left" && printf 'edited\n' > "$GS_TREE/.toolbox/base/shared"
  gs_work "$(gs_command "$GS_FULL_CHECK" "${GS_CD}git -c status.showUntrackedFiles=normal worktree remove")"
  assert_exit 0 "$GS_RC"
  [ ! -e "$GS_TREE/.toolbox/base" ] || _fail "the other worktree is still there"
  case $(git -C "$GS_REPO" worktree list) in *.toolbox/base*) _fail "git still lists the other worktree" ;; esac
  assert_eq "$tip" "$(git -C "$GS_TREE" rev-parse HEAD)" "the build's tip"
}

# Each place that runs the full check sorts its failures by the same steps.
test_each_full_check_reads_its_steps() {
  gs_says "$GS_BUILD" '## Finish' '3. If another wave' 'steps/full-check.md' "the build's Finish"
  gs_says "$GS_LANDING" '2. Take in' '4. Check that' '`full-check.md`' "landing"
  gs_says "$GS_PARALLEL" '## At a pause' '2. If another wave' '`full-check.md`' "a pause"
}

# Finish records where the full check ran, in a line the ledger has, and landing
# reads that line, so that it runs the check only on code it hasn't run on.
test_finish_and_landing_share_the_checked_line() {
  grep -qx 'Checked: <full commit>' "$GS_LEDGER_CONTRACT" || _fail "the ledger has no Checked line"
  gs_says "$GS_BUILD" '## Finish' '3. If another wave' 'add the `Checked:` line' "Finish"
  gs_says "$GS_LANDING" '2. Take in' '4. Check that' 'has a `Checked:` line' "landing"
}

test_scripts_read_the_ledger_the_skill_describes() {
  local out prompt
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  cd "$GS_TREE" || return 1
  assert_contains "$("$PLUGIN/bin/build-status")" "Unfinished build in $GS_TREE
Spec: docs/specs/thing.md
Ledger: $GS_LEDGER
" "build-status"
  out=$("$PLUGIN/bin/review-prep" branch --ledger "$GS_LEDGER")
  assert_contains "$out" "range=$(git rev-parse main)..$(git rev-parse thing)" "review-prep"
  prompt=$(cat "$(dirname "$GS_LEDGER")/review-branch.md")
  assert_contains "$prompt" "$GS_TREE/docs/specs/thing.md" "the spec in the prompt"
  assert_contains "$prompt" "groups 1 and 2" "the part in the prompt"
  gs_ledger > "$GS_LEDGER"
  assert_eq "" "$("$PLUGIN/bin/build-status")" "build-status of a finished build"
}

# gs_outline <contract> <repo> <main file> <n> <stream> <path>...: the outline
# of wave <n> at the path that <contract> gives, with its first lines filled in
# and each <path> on its Relies on list, each written in <repo>. Sets GS_OUTLINE.
gs_outline() {
  local contract=$1 repo=$2 spec=$3 n=$4 stream=$5 header name path
  shift 5
  name=${spec##*/}
  GS_OUTLINE=$(grep -o '`docs/build/outlines/[^`]*\.md`' "$contract" | head -1 | tr -d '`')
  GS_OUTLINE=${GS_OUTLINE//<n>/$n}
  GS_OUTLINE=${GS_OUTLINE//<stream>/$stream}
  GS_OUTLINE=${GS_OUTLINE//<spec name>/${name%.md}}
  header=$(awk '/^```text$/ { on = 1; next } /^```$/ { on = 0 } on' "$contract")
  header=${header//<stream>/$stream}
  header=${header//<n>/$n}
  header=${header//<the main file\'s path>/$spec}
  for path in "$@"; do
    header=${header/<path>/$path}
    mkdir -p "$repo/${path%/*}" && printf '# %s\n' "$path" > "$repo/$path" || return 1
  done
  case $header$GS_OUTLINE in *'<'*) _fail "the outline holds a value the test doesn't fill: $GS_OUTLINE $header"; return 1 ;; esac
  mkdir -p "$repo/${GS_OUTLINE%/*}" && printf '%s\n\n## Shape\n' "$header" > "$repo/$GS_OUTLINE"
}

# One session's outline, with its path and first lines from the spec contract.
test_review_prep_commands_in_the_text() {
  local rows option folder range trees others prefix row
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" || return 1
  gs_outline "$GS_PLUGIN/contracts/spec.md" "$GS_TREE" docs/specs/thing.md 2 "" \
    docs/specs/thing/api.md docs/specs/thing/data.md || return 1
  gs_commit "$GS_TREE" "Task 1.1, and the outline of wave 2"
  PATH="$GS_PLUGIN/bin:$PATH"
  prefix="$GS_CD$(gs_named review-prep)"
  rows=$(sed -n 's#^ *|.*| `\('"$prefix"' [^`]*\)`.*#\1#p' "$GS_REVIEW")
  option=$(grep -o '`--spec [^`]*`' "$GS_REVIEW" | head -1 | tr -d '`')
  [ -n "$option" ] || _fail "no --spec option for a tree review"
  trees=$(printf '%s\n' "$rows" | grep " tree")
  others=$(printf '%s\n' "$rows" | grep -v " tree")
  for row in "$prefix tree" "$prefix tree --base <branch it started from>" "$prefix tree --base HEAD"; do
    printf '%s\n' "$trees" | grep -Fxq -- "$row" || _fail "no tree row [$row]"
  done
  [ "$(printf '%s\n' "$trees" | wc -l)" -eq 3 ] || _fail "the text has other tree rows than the whole project, a branch and the uncommitted changes"
  gs_work "$others" spec docs/specs/thing.md outline "$GS_OUTLINE" ledger "$GS_LEDGER"
  folder="$GS_TREE/.toolbox/thing"
  range="range=$(git -C "$GS_TREE" rev-parse main)..$(git -C "$GS_TREE" rev-parse thing)"
  assert_eq "prompt=$folder/spec/review-spec.md
prompt=$folder-wave-2/spec/review-spec.md
prompt=$folder/review-branch.md
$range
" "$GS_OUT" "output of the rows for a spec and a branch"
  printf 'changed\n' > "$GS_TREE/built"
  gs_work "$trees
$(printf '%s\n' "$trees" | sed "s#\$# $option#")" spec docs/specs/thing.md 'branch it started from' main
  assert_eq "$(printf 'prompt=%s/tree/review-tree.md\n' "$folder" "$folder" "$folder" "$folder" "$folder" "$folder")
" "$GS_OUT" "output of the tree rows, with and without a spec"
}

# The outline's path and first lines come from the streams contract. The plan is a
# main file, with its cut and a shared unit in parts.
test_review_commands_for_a_parallel_plan_and_an_outline() {
  local repo spec=docs/specs/plan.md cut=docs/specs/plan/wave-1.md commands
  export GIT_CONFIG_GLOBAL=/dev/null
  repo=$(new_repo "$TEST_TMP/a b") || return 1
  PATH="$GS_PLUGIN/bin:$PATH"
  gs_outline "$GS_PLUGIN/contracts/streams.md" "$repo" "$spec" 1 api "$cut" docs/specs/plan/api.md || return 1
  printf '# Plan\n\nStatus: approved 2026-12-10\n\n## Parallel streams\n\nWave 1: `%s`\n' "$cut" > "$repo/$spec"
  gs_commit "$repo" "A parallel plan in parts and an outline" || return 1
  commands="$(sed -n 's#.*`\('"$GS_CD$(gs_named review-prep)"' spec [^`]*\)`.*#\1#p' "$GS_COORDINATION" | sort -u)
$(gs_command "$GS_PARALLEL" "$(gs_named review-prep) spec")" || return 1
  gs_run "$repo" "$commands" outline "$GS_OUTLINE" spec "$spec" n 2 worktree "$repo"
  assert_eq "prompt=$repo/.toolbox/wave-1-api/spec/review-spec.md
prompt=$repo/.toolbox/plan-wave-2/spec/review-spec.md
" "$GS_OUT" "output"
}

# gs_start_group <n>: the build skill's Group line for group <n>, with the hash its
# command prints, added to the ledger.
gs_start_group() {
  local line commit
  line=$(gs_ledger | grep '^Group ')
  [ -n "$line" ] || { _fail "no Group line in the ledger"; return 1; }
  gs_work "$(sed -n '/^## Build/,/^- Give each group/s/.*`\('"$GS_CD"'git rev-parse [^`]*\)`.*/\1/p' "$GS_BUILD")"
  commit=$(printf '%s' "$GS_OUT" | tr -d '\n')
  line=${line//<group>/$1}
  printf '%s\n' "${line//<commit>/$commit}" >> "$GS_LEDGER"
}

test_group_review_commands_in_the_text() {
  local group tip first folder
  gs_start || return 1
  PATH="$GS_PLUGIN/bin:$PATH"
  folder="$GS_TREE/.toolbox/thing"
  group=$(sed -n 's#.*`\('"$GS_CD$(gs_named review-prep)"' group [^`]*\)`.*#\1#p' "$GS_BUILD")
  tip=$(sed -n 's/.*add `\(--tip [^`]*\)`.*/\1/p' "$GS_BUILD")
  [ -n "$tip" ] || _fail "no option for a group with later commits"
  gs_start_group 1 || return 1
  printf 'one\n' > "$GS_TREE/one" && gs_commit "$GS_TREE" "Task 1.1"
  first=$(git -C "$GS_TREE" rev-parse HEAD)
  gs_start_group 2
  printf 'two\n' > "$GS_TREE/two" && gs_commit "$GS_TREE" "Task 2.1"
  gs_work "$group $tip" ledger "$GS_LEDGER" n 1 commit "$first"
  assert_eq "prompt=$folder/group-1/review-group.md
range=$(git -C "$GS_TREE" rev-parse main)..$first
" "$GS_OUT" "group 1, with group 2 committed after it"
  gs_work "$group" ledger "$GS_LEDGER" n 2
  assert_eq "prompt=$folder/group-2/review-group.md
range=$first..$(git -C "$GS_TREE" rev-parse HEAD)
" "$GS_OUT" "group 2"
}

test_review_command_for_a_fix_after_the_full_check() {
  local command before part
  gs_start || return 1
  PATH="$GS_PLUGIN/bin:$PATH"
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  before=$(git -C "$GS_TREE" rev-parse HEAD)
  printf 'fixed\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "The fix"
  command=$(gs_command "$GS_BUILD" "${GS_CD}$(gs_named review-prep) branch") || return 1
  part=$(printf '%s' "$command" | sed -n 's/.*--part "\([^"]*\)".*/\1/p')
  gs_work "$command" ledger "$GS_LEDGER" 'commit before the fix' "$before"
  assert_eq "prompt=$GS_TREE/.toolbox/thing/review-branch.md
range=$before..$(git -C "$GS_TREE" rev-parse HEAD)
" "$GS_OUT" "output"
  assert_contains "$(cat "$GS_TREE/.toolbox/thing/review-branch.md")" "built here: $part" "the part in the prompt"
}

test_review_command_for_a_streams_follow_up() {
  local command before
  gs_start || return 1
  PATH="$GS_PLUGIN/bin:$PATH"
  command=$(gs_command "$GS_COORDINATION" "${GS_CD}$(gs_named review-prep) branch --base") || return 1
  before=$(git -C "$GS_TREE" rev-parse HEAD)
  printf 'more\n' > "$GS_TREE/more" && gs_commit "$GS_TREE" "A follow-up"
  gs_work "$command" \
    'commit before the follow-up' "$before" spec docs/specs/thing.md 'the follow-up' 'the more file'
  assert_eq "prompt=$GS_TREE/.toolbox/thing/review-branch.md
range=$before..$(git -C "$GS_TREE" rev-parse HEAD)
" "$GS_OUT" "output"
  assert_contains "$(cat "$GS_TREE/.toolbox/thing/review-branch.md")" "Spec: \`$GS_TREE/docs/specs/thing.md\`
- Part of the spec built here: the more file" "the spec and the part in the prompt"
}

test_outside_review_commands_in_the_text() {
  local folder first later
  gs_start || return 1
  folder=$(dirname "$GS_LEDGER")
  printf 'Review this.\n' | tee "$folder/review-branch.md" > "$folder/review-2.md"
  mkdir "$TEST_TMP/stubbin" && ln -s "$STUB_DIR/$GS_REVIEWER" "$TEST_TMP/stubbin/" || return 1
  export STUB_AGY_DIR="$TEST_TMP/agy" STUB_CLAUDE_DIR="$TEST_TMP/claude"
  PATH="$GS_PLUGIN/bin:$TEST_TMP/stubbin:$PATH"
  # What claude-review's sandbox needs on Linux.
  fake_command bwrap :
  fake_command socat :
  first=$(gs_commands "$GS_REVIEW" '3. Start both' '4. Wait for both')
  later=$(gs_commands "$GS_REVIEW" '2. Resume the outside reviewer' '3. Resume your own')
  gs_work "$first" prompt "$folder/review-branch.md" folder "$folder"
  assert_eq $'ok conversation=conv-1\n' "$GS_OUT" "the first round"
  assert_file "$folder/outside-1.md"
  # The stub answers as conv-1 unless it is told to resume another conversation.
  gs_work "$later" folder "$folder" round 2 conversation conv-9
  assert_eq $'ok conversation=conv-9\n' "$GS_OUT" "a later round"
  assert_file "$folder/outside-2.md"
}

# gs_says <file> <from> <to> <text> <case>: asserts that <text> is in the file,
# from the first line that holds <from> up to the next that holds <to>, with its
# lines joined.
gs_says() {
  local part
  part=$(awk -v from="$2" -v to="$3" '
    !on { if (!index($0, from)) next; on = 1; print; next }
    index($0, to) { exit }
    { print }' "$1" | tr -s ' \n' '  ')
  assert_contains "$part" "$4" "$5"
}

# Each message that starts or resumes the own reviewer names the file for its
# report: own-1.md in a first round, and own-<round>.md in a later one. A fresh
# reviewer in a later round starts with its prompt alone, so that only the
# round's message names a report.
test_own_reviewer_messages_name_the_report() {
  local first='`Read <prompt> and follow it. Write your report to <folder>/own-1.md.`'
  local later='Write your report to <folder>/own-<round>.md.`'
  local fresh='`Read <prompt> and follow it.`'
  gs_says "$GS_REVIEW" '3. Start both' '4. Wait for both' "$first" "a review's first round"
  gs_says "$GS_REVIEW" '3. Resume your own' '4. Wait for' "\`Read <folder>/review-<round>.md and follow it. $later" \
    "a review's later round"
  gs_says "$GS_BUILD" '**After each report:**' '4. Read' "$first" "a group's first round"
  gs_says "$GS_BUILD" 'when another round runs' '5. Then add' "$later" "a group's later round"
  gs_says "$GS_REVIEW" '3. Resume your own' '4. Wait for' "$fresh" "a fresh reviewer in a review's later round"
  gs_says "$GS_BUILD" 'when another round runs' '5. Then add' "$fresh" "a fresh reviewer in a group's later round"
  gs_says "$GS_BUILD" '## Finish' 'review-prep branch' "$first" "the fix review at Finish"
  gs_says "$GS_COORDINATION" 'asks for a follow-up' 'Merge as above' "$first" "a stream's follow-up"
}

# A review that may leave its sandbox, through the owner's auto review or allow
# rules, can write on the owner's account.
test_codex_review_commands_in_the_text() {
  local folder runs first later round options
  gs_start || return 1
  folder=$(dirname "$GS_LEDGER")
  printf 'Review this.\n' > "$folder/review-branch.md"
  printf 'Confirm the fixes.\n' > "$folder/review-2.md"
  mkdir "$TEST_TMP/stubbin" && ln -s "$STUB_DIR/codex" "$TEST_TMP/stubbin/" || return 1
  export STUB_CODEX_DIR="$TEST_TMP/codex"
  PATH="$TEST_TMP/stubbin:$PATH"
  runs=$(gs_commands "$GS_CODEX" '# ' 'no line holds this' | grep -F "${GS_CD}EMCE_TOOLBOX_NO_DISK_CHECK=1 codex exec ")
  first=$(printf '%s\n' "$runs" | grep -v ' resume ')
  later=$(printf '%s\n' "$runs" | grep ' resume ')
  assert_eq "1 1" "$(printf '%s' "$first" | grep -c .) $(printf '%s' "$later" | grep -c .)" "a first and a resumed run" || return 1
  gs_work "$first" prompt "$folder/review-branch.md" folder "$folder"
  assert_exit 0 "$GS_RC"
  assert_eq "Verdict: approved" "$(cat "$folder/codex-1.md")" "the first round's review"
  assert_contains "$(cat "$folder/codex-1.log")" "session id: session-1" "the first round's log"
  gs_work "$later" folder "$folder" round 2 'session id' session-1
  assert_exit 0 "$GS_RC"
  assert_eq "Verdict: approved" "$(cat "$folder/codex-2.md")" "a later round's review"
  assert_eq "$GS_TREE
Review this.
$GS_TREE
Confirm the fixes." "$(cd "$STUB_CODEX_DIR" && cat 1.cwd 1.prompt 2.cwd 2.prompt)" "where each round ran, and its prompt"
  assert_eq "1
1" "$(cd "$STUB_CODEX_DIR" && cat 1.no_disk_check 2.no_disk_check)" "disk check suppressed"
  assert_contains "$(cat "$STUB_CODEX_DIR/2.args")" $'\nresume\n' "a later round resumes"
  assert_contains "$(cat "$STUB_CODEX_DIR/2.args")" $'\nsession-1\n' "the session resumed"
  for round in 1 2; do
    options=$'\n'$(sed '/^resume$/,$d' "$STUB_CODEX_DIR/$round.args")$'\n'
    assert_contains "$options" $'\n--sandbox\nread-only\n' "round $round's sandbox"
    assert_contains "$options" $'\n-c\napprovals_reviewer=user\n' "round $round's approvals"
    assert_contains "$options" $'\n--ignore-rules\n' "round $round's rules"
  done
}

# Codex's third reviewer is Gemini, through agy.
gs_gemini_review_commands_in_the_text() {
  local gemini="$GS_PLUGIN/steps/gemini.md" folder first later
  gs_start || return 1
  gs_command "$gemini" "$(gs_named review-check) gemini" > /dev/null || return 1
  folder=$(dirname "$GS_LEDGER")
  printf 'Review this.\n' | tee "$folder/review-branch.md" > "$folder/review-2.md"
  mkdir "$TEST_TMP/stubbin" && ln -s "$STUB_DIR/agy" "$TEST_TMP/stubbin/" || return 1
  export STUB_AGY_DIR="$TEST_TMP/agy"
  PATH="$TEST_TMP/stubbin:$PATH"
  first=$(gs_commands "$gemini" 'Start it with the others' 'later round resumes it')
  later=$(gs_commands "$gemini" 'later round resumes it' 'Gemini failed')
  gs_work "$first" prompt "$folder/review-branch.md" folder "$folder"
  assert_eq $'ok conversation=conv-1\n' "$GS_OUT" "the first round"
  assert_eq "Verdict: approved" "$(cat "$folder/gemini-1.md")" "the first round's review"
  # The stub answers as conv-1 unless it is told to resume another conversation.
  gs_work "$later" folder "$folder" round 2 conversation conv-9
  assert_eq $'ok conversation=conv-9\n' "$GS_OUT" "a later round"
  assert_eq "Verdict: approved" "$(cat "$folder/gemini-2.md")" "a later round's review"
}

test_codex_gemini_review_commands_in_the_text() { gs_codex gs_gemini_review_commands_in_the_text; }

test_set_aside_keeps_all_work() {
  local stash
  gs_start && gs_other_build || return 1
  printf 'finished\n' > "$GS_TREE/finished" && gs_commit "$GS_TREE" "Task 1.1"
  printf 'one\nTWO\nthree\n' > "$GS_TREE/shared" && gs_commit "$GS_TREE" "Task 1.2, first"
  printf 'one\nTWO 2\nthree\n' > "$GS_TREE/shared" && gs_commit "$GS_TREE" "Task 1.2, second"
  # The task is half done when a second builder reports finished work, which is
  # committed by path.
  printf 'one\nTWO 3\nthree\n' > "$GS_TREE/shared"
  printf 'half\n' > "$GS_TREE/half"
  printf 'second\n' > "$GS_TREE/second"
  git -C "$GS_TREE" add -- second && git -C "$GS_TREE" commit -q -m "Task 2.1" -- second

  gs_set_aside 'HEAD~1 HEAD~2'
  assert_exit 0 "$GS_RC"
  stash=$(printf '%s' "$GS_OUT" | sed -n 's/^\([0-9a-f]*\) On thing: set aside: Task 1\.2$/\1/p')
  assert_eq 40 "${#stash}" "the length of this build's one stash commit"
  assert_eq "" "$(git -C "$GS_TREE" status --short)" "status after"
  assert_eq $'one\ntwo\nthree' "$(cat "$GS_TREE/shared")" "the task's change"
  assert_no_file "$GS_TREE/half"
  assert_eq finished "$(cat "$GS_TREE/finished")" "an earlier task"
  assert_eq second "$(cat "$GS_TREE/second")" "the second builder's work"
  assert_file "$GS_LEDGER"

  # Another build stashes again, and this one lands.
  printf 'x\n' > "$GS_OTHER/more" && git -C "$GS_OTHER" stash push -q --include-untracked -m later
  gs_land_in_worktree
  gs_land_in_main
  assert_exit 0 "$GS_RC"
  assert_no_file "$GS_TREE"
  assert_eq 3 "$(git -C "$GS_REPO" stash list | grep -c .)" "stashes in the repository"
  assert_eq half "$(git -C "$GS_REPO" show "$stash^3:half")" "the stashed new file"
  assert_eq $'one\nTWO 3\nthree' "$(git -C "$GS_REPO" show "$stash:shared")" "the stashed edit"
}

test_set_aside_with_nothing_to_stash() {
  gs_start && gs_other_build || return 1
  printf 'bad\n' > "$GS_TREE/bad" && gs_commit "$GS_TREE" "Task 1.2"
  gs_set_aside HEAD
  assert_exit 0 "$GS_RC"
  assert_not_contains "$GS_OUT" "On thing:" "this build's stashes"
  assert_no_file "$GS_TREE/bad"
  assert_contains "$(git -C "$GS_REPO" stash list)" "On other: set aside: Task 1.2" "the other build's stash"
}

test_set_aside_when_the_revert_conflicts() {
  local go_on
  gs_start || return 1
  printf 'one\nTWO\nthree\n' > "$GS_TREE/shared" && gs_commit "$GS_TREE" "Task 1.2"
  printf 'one\nTWO\nTHREE\n' > "$GS_TREE/shared" && gs_commit "$GS_TREE" "Task 1.3"
  printf 'half\n' > "$GS_TREE/half"
  gs_set_aside HEAD~1
  assert_contains "$GS_OUT" "CONFLICT" "the revert"
  go_on=$(sed -n 's/.*`\('"$GS_CD"'git revert --continue[^`]*\)`.*/\1/p' "$GS_BUILD")
  printf 'one\ntwo\nTHREE\n' > "$GS_TREE/shared"
  gs_work "${GS_CD}git add shared
$go_on"
  assert_exit 0 "$GS_RC"
  assert_eq "" "$(git -C "$GS_TREE" status --short)" "status after"
  assert_eq $'one\ntwo\nTHREE' "$(git -C "$GS_TREE" show HEAD:shared)" "the later task's work"
  assert_eq half "$(git -C "$GS_TREE" show 'stash@{0}^3:half')" "the stashed work"
}

test_landing_on_a_moved_base() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  gs_move_base || return 1
  printf 'one\ntwo\nmine\n' > "$GS_REPO/shared"
  printf 'mine\n' > "$GS_REPO/untracked"

  gs_land_in_worktree
  assert_exit 0 "$GS_RC"
  gs_land_in_main
  assert_exit 0 "$GS_RC"
  assert_eq $'Task 1.1\nMeanwhile' "$(git -C "$GS_REPO" log -2 --format=%s)" "main's history"
  assert_eq built "$(cat "$GS_REPO/built")" "the merged file"
  assert_eq $'one\ntwo\nmine' "$(cat "$GS_REPO/shared")" "the owner's uncommitted edit"
  assert_eq mine "$(cat "$GS_REPO/untracked")" "the owner's new file"
  assert_no_file "$GS_TREE"
  assert_eq "" "$(git -C "$GS_REPO" branch --list thing)" "the branch"
}

# gs_stacked: gs_start, with wave 1 built on the branch thing, and wave 2 stacked
# on it in the same worktree, as the build skill says. Sets GS_BRANCH to wave 2's.
gs_stacked() {
  local switch
  gs_start || return 1
  switch=$(gs_command "$GS_BUILD" "${GS_CD}git switch -c") || return 1
  printf 'one\n' > "$GS_TREE/one" && gs_commit "$GS_TREE" "Wave 1" || return 1
  GS_BRANCH=thing-wave-2
  gs_work "$switch" name "$GS_BRANCH"
  assert_exit 0 "$GS_RC" || return 1
  gs_start_ledger thing "$GS_BRANCH"
  printf 'two\n' > "$GS_TREE/two" && gs_commit "$GS_TREE" "Wave 2"
}

test_stacked_waves_branch_review_holds_only_its_own_wave() {
  gs_stacked || return 1
  cd "$GS_TREE" || return 1
  assert_contains "$("$GS_PLUGIN/bin/review-prep" branch --ledger "$GS_LEDGER")" \
    "range=$(git rev-parse thing)..$(git rev-parse thing-wave-2)" "wave 2's commits"
}

# Without the option that the text adds to the rebase, wave 1's branch keeps the
# commits from before it, and git refuses to delete it.
test_landing_stacked_waves_on_a_moved_base() {
  local option delete
  gs_stacked && gs_move_base || return 1
  option=$(sed -n 's/.*add `\(--[a-z-]*\)`.*/\1/p' "$GS_LANDING")
  [ -n "$option" ] || { _fail "no option for the rebase of stacked waves"; return 1; }
  delete=$(gs_commands "$GS_LANDING" '6. Only when' '**When git refuses**' | tail -1)
  sed "s/git rebase \"/git rebase $option \"/" "$GS_LANDING" > "$TEST_TMP/landing.md"
  GS_LANDING="$TEST_TMP/landing.md"

  gs_land_in_worktree
  assert_exit 0 "$GS_RC"
  gs_land_in_main
  assert_exit 0 "$GS_RC"
  gs_run "$GS_REPO" "$delete" 'main checkout' "$GS_REPO" branch thing
  assert_exit 0 "$GS_RC"
  assert_eq $'Wave 2\nWave 1\nMeanwhile' "$(git -C "$GS_REPO" log -3 --format=%s)" "main's history"
  assert_no_file "$GS_TREE"
  assert_eq "* main" "$(git -C "$GS_REPO" branch)" "the branches left"
}

# With status.showUntrackedFiles=no, git removes a worktree that holds new files,
# so the status command must show them whatever the settings.
test_landing_shows_what_the_worktree_still_holds() {
  gs_start || return 1
  git -C "$GS_REPO" config status.showUntrackedFiles no
  printf 'local.db\n' >> "$GS_REPO/.git/info/exclude"
  printf 'data\n' > "$GS_TREE/local.db"
  printf 'new\n' > "$GS_TREE/new"
  printf 'edit\n' > "$GS_TREE/shared"
  gs_land_in_worktree
  assert_eq "## thing" "${GS_OUT%%$'\n'*}" "the first line, which names the branch"
  assert_contains "$GS_OUT" " M shared" "an edit"
  assert_contains "$GS_OUT" "?? new" "a new file"
  assert_contains "$GS_OUT" "!! local.db" "an ignored file"
}

test_landing_never_removes_uncommitted_work() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  printf 'new\n' > "$GS_TREE/new"
  gs_land_in_main
  gs_refused "a new file in the worktree"
  assert_eq new "$(cat "$GS_TREE/new")" "the new file"
  rm "$GS_TREE/new"
  printf 'edit\n' > "$GS_TREE/shared"
  gs_land_in_main
  gs_refused "an edit in the worktree"
  assert_eq edit "$(cat "$GS_TREE/shared")" "the edit"
  git -C "$GS_TREE" checkout -q -- shared
  git -C "$GS_REPO" config status.showUntrackedFiles no
  printf 'after\n' > "$GS_TREE/after"
  gs_land_in_main
  gs_refused "a new file after step 1, with status.showUntrackedFiles=no"
  assert_eq after "$(cat "$GS_TREE/after")" "the new file after step 1"
}

# Archiving a stream deletes its worktree, ignored files included.
test_stream_archive_check_shows_what_the_worktree_still_holds() {
  gs_start || return 1
  git -C "$GS_REPO" config status.showUntrackedFiles no
  printf 'local.db\n' >> "$GS_REPO/.git/info/exclude"
  printf 'data\n' > "$GS_TREE/local.db"
  printf 'new\n' > "$GS_TREE/new"
  gs_archive_check thing "$GS_TREE"
  assert_exit 0 "$GS_RC"
  assert_contains "$GS_OUT" "?? new" "a new file"
  assert_contains "$GS_OUT" "!! local.db" "an ignored file"
}

test_landing_never_overwrites_the_main_checkout() {
  local before file
  gs_start || return 1
  for file in shared new local.cfg; do printf 'branch\n' > "$GS_TREE/$file"; done
  gs_commit "$GS_TREE" "Task 1.1"
  before=$(git -C "$GS_REPO" rev-parse main)
  printf 'local.cfg\n' >> "$GS_REPO/.git/info/exclude"

  for file in shared new local.cfg; do
    printf 'mine\n' > "$GS_REPO/$file"
    gs_merge
    gs_refused "the owner's $file"
    assert_eq mine "$(cat "$GS_REPO/$file")" "the owner's $file"
    assert_eq "$before" "$(git -C "$GS_REPO" rev-parse main)" "main, with the owner's $file"
    rm "$GS_REPO/$file"
    git -C "$GS_REPO" checkout -q -- shared
  done
}

test_landing_when_the_base_moves_again() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  gs_land_in_worktree
  gs_move_base || return 1
  gs_merge
  gs_refused "a moved base"
  gs_land_in_worktree
  gs_land_in_main
  assert_exit 0 "$GS_RC"
  assert_eq built "$(cat "$GS_REPO/built")" "the merged file"
  assert_eq moved "$(cat "$GS_REPO/moved")" "the base branch's file"
}

test_landing_checks_the_main_checkouts_branch() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  git -C "$GS_REPO" switch -q -c owners
  gs_landing_step '4. Check that' '5. Merge' "$GS_TREE"
  assert_eq $'owners\n' "$GS_OUT" "what the check prints before the merge"
}

test_landing_never_deletes_an_unmerged_branch() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  gs_remove
  [ "$GS_RC" -ne 0 ] || _fail "git didn't refuse"
  assert_eq built "$(git -C "$GS_REPO" show thing:built)" "the unmerged work"
}

test_landing_from_inside_the_worktree() {
  gs_start || return 1
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  gs_land_in_worktree
  gs_merge "$GS_TREE"
  assert_exit 0 "$GS_RC"
  assert_eq built "$(cat "$GS_REPO/built")" "the merged file"
  assert_file "$GS_TREE/built"
}

test_landing_a_detached_worktree() {
  local branch
  gs_start || return 1
  git -C "$GS_TREE" switch -q --detach
  git -C "$GS_REPO" branch -q -d thing
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  gs_land_in_worktree
  assert_contains "$GS_OUT" "## HEAD (no branch)" "the status"
  branch=$(sed -n 's/.*`\('"$GS_CD"'git switch [^`]*\)`.*/\1/p' "$GS_LANDING")
  gs_work "$branch" branch thing
  gs_land_in_worktree
  assert_contains "$GS_OUT" "## thing" "the status on a branch"
  gs_land_in_main
  assert_exit 0 "$GS_RC"
  assert_eq built "$(cat "$GS_REPO/built")" "the merged file"
}

# gs_detached <commit>: gs_repo, its main checkout on main, with feature a commit
# ahead, and a worktree on a detached HEAD at <commit>, as Codex's desktop app
# makes. Sets GS_TREE too. The feature commit takes none of the owner's work.
gs_detached() {
  gs_repo || return 1
  GS_TREE="$GS_REPO/$GS_WORKTREES/detached"
  git -C "$GS_REPO" switch -q -c feature || return 1
  printf 'feature\n' > "$GS_REPO/feature"
  git -C "$GS_REPO" add feature && git -C "$GS_REPO" commit -q -m "The feature" -- feature &&
    git -C "$GS_REPO" switch -q main || return 1
  git -C "$GS_REPO" worktree add -q --detach "$GS_TREE" "$1"
}

test_build_in_a_detached_worktree_starts_from_its_branch() {
  local find switch main feature
  gs_detached feature || return 1
  find=$(gs_command "$GS_BUILD" "${GS_CD}git for-each-ref") &&
    switch=$(gs_command "$GS_BUILD" "${GS_CD}git switch -c") || return 1
  main=$(git -C "$GS_REPO" rev-parse main)
  feature=$(git -C "$GS_REPO" rev-parse feature)
  gs_work "$find"
  assert_eq $'feature\n' "$GS_OUT" "the branches at the worktree's commit"
  gs_work "$switch" name thing
  assert_exit 0 "$GS_RC"
  assert_eq thing "$(git -C "$GS_TREE" branch --show-current)" "the build's branch"
  gs_start_ledger feature
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"

  cd "$GS_TREE" || return 1
  assert_contains "$("$GS_PLUGIN/bin/review-prep" branch --ledger "$GS_LEDGER")" \
    "range=$feature..$(git rev-parse thing)" "the branch review's commits"
  gs_work "$(gs_commands "$GS_LANDING" '## Merge' '4. Check that')" base feature
  assert_exit 0 "$GS_RC"
  gs_merge "" feature
  assert_exit 99 "$GS_RC"
  assert_eq "$main" "$(git -C "$GS_REPO" rev-parse main)" "main, which isn't the base"
  assert_eq built "$(cat "$GS_TREE/built")" "the worktree's work"
}

test_detached_worktree_at_two_branches_or_none() {
  local find
  gs_detached main || return 1
  git -C "$GS_REPO" branch other main || return 1
  find=$(gs_command "$GS_BUILD" "${GS_CD}git for-each-ref") || return 1
  gs_work "$find"
  assert_eq $'main\nother\n' "$GS_OUT" "two branches at the worktree's commit"
  git -C "$GS_REPO" branch -q -D other && gs_move_base || return 1
  gs_work "$find"
  assert_eq $'\n' "$GS_OUT" "no branch at the worktree's commit"
}

# gs_streams: two streams' worktrees, cut from the same commit. Sets GS_A and GS_B.
gs_streams() {
  export GIT_CONFIG_GLOBAL=/dev/null
  GS_REPO=$(new_repo "$TEST_TMP/a b") || return 1
  printf '.claude/\n.worktrees/\nlocal.cfg\n' >> "$GS_REPO/.git/info/exclude"
  mkdir -p "$GS_REPO/docs/build"
  printf 'first\n' > "$GS_REPO/docs/build/coordination.md"
  printf 'entry\n' > "$GS_REPO/shared"
  gs_commit "$GS_REPO" "Kickoff" || return 1
  gs_stream a && GS_A=$GS_STREAM && gs_stream b && GS_B=$GS_STREAM
}

# gs_stream <stream> [<wave>]: a stream's worktree. The harness makes it, on the
# branch that it gives the stream or on a detached HEAD, and then the text has it
# make any other. Sets GS_STREAM to its path.
gs_stream() {
  local switch
  GS_STREAM="$GS_REPO/.claude/worktrees/$1-${2:-1}"
  if [ -n "$GS_GIVEN" ]; then
    git -C "$GS_REPO" worktree add -q -b "$GS_GIVEN${GS_STREAM##*/}" "$GS_STREAM" || return 1
  else
    git -C "$GS_REPO" worktree add -q --detach "$GS_STREAM" main || return 1
  fi
  switch=$(sed -n 's/.*`\(git switch -c [^`]*\)`.*/\1/p' "$GS_COORDINATION")
  [ -n "$switch" ] || return 0
  gs_run "$GS_STREAM" "$switch" stream "$1" n "${2:-1}"
  assert_exit 0 "$GS_RC"
}

# gs_stream_merge <worktree> <from> <to>: the merge's commands between the two lines.
gs_stream_merge() {
  gs_steps "$GS_COORDINATION" "$2" "$3" "$1" \
    'main checkout' "$GS_REPO" branch "$(git -C "$1" branch --show-current)"
}

# gs_archive_check <branch> <worktree>: what the coordinator runs before it ends a
# stream.
gs_archive_check() {
  gs_run "$GS_REPO" "$(gs_commands "$GS_PARALLEL" '## When a stream finishes' '4. Call')" \
    branch "$1" worktree "$2"
}

# gs_end_stream <worktree>: ends its stream as its harness does, dirty or not, and
# then runs the text's commands for its branch, in the main checkout. Antigravity
# deletes the worktree's folder but not git's record of it, and the branch it gave
# the stream. Codex's app deletes both, and the text waits until neither shows.
# Sets GS_BRANCH, the one it was on.
gs_end_stream() {
  GS_BRANCH=$(git -C "$1" branch --show-current)
  rm -rf "$1" || return 1
  if [ -n "$GS_GIVEN" ]; then
    git -C "$GS_REPO" branch -q -D "$GS_GIVEN${1##*/}" || return 1
    gs_run "$GS_REPO" "$(gs_text_commands "$GS_PARALLEL" | grep -E '^git (worktree prune|branch -d)')" branch "$GS_BRANCH"
    return
  fi
  gs_step_says_main "$GS_PARALLEL" 'branch -d' && git -C "$GS_REPO" worktree prune || return 1
  if gs_worktree_shown "$1"; then
    _fail "the text waits on a worktree that the app removed"
    return 1
  fi
  gs_run "$GS_REPO" "$(gs_text_commands "$GS_PARALLEL" | grep -E '^git branch -d ')" branch "$GS_BRANCH"
}

# gs_archive_step: step 3 of "When a stream finishes", the one that archives, on
# one line.
gs_archive_step() {
  awk '/^## When a stream finishes/ { on = 1 } on && /^3\. / { step = 1 } on && /^4\. / { exit } step' "$GS_PARALLEL" |
    tr -s '\n ' ' '
}

# Archiving deletes the worktree, ignored files and commits not on main included,
# so the step gives its checks before any action that archives, the harness's own
# call included.
test_stream_archive_step_checks_before_it_archives() {
  local step check action before
  step=$(gs_archive_step)
  case $step in *"\`$GS_ARCHIVE\`"*) ;; *) _fail "parallel.md: the archive step doesn't call $GS_ARCHIVE" ;; esac
  for check in 'git log --oneline "main..<branch>"' \
    'git -C "<worktree>" status --short --ignored --untracked-files=normal'; do
    case $step in *"$check"*) ;; *) _fail "parallel.md: the archive step has no [$check]"; return ;; esac
    before=${step%%"$check"*}
    for action in archive_session manage_subagents set_thread_archived 'git worktree prune' 'git branch -d'; do
      case $before in *"$action"*) _fail "parallel.md: [$action] comes before [$check]" ;; esac
    done
  done
}

# gs_worktree_shown <worktree>: whether what the text waits on before it deletes a
# stream's branch shows the worktree: its folder, or the archive step's
# `git worktree list`, run in the main checkout.
gs_worktree_shown() {
  local list
  list=$(gs_archive_step | grep -o '`git worktree list`' | tr -d '`')
  if [ "$list" != "git worktree list" ]; then
    _fail "parallel.md: the archive step doesn't wait on \`git worktree list\`"
    return 0
  fi
  [ ! -e "$1" ] || return 0
  gs_run "$GS_REPO" "$list"
  case $GS_OUT in "$1 "* | *$'\n'"$1 "*) return 0 ;; esac
  return 1
}

# gs_may_archive <branch> <worktree>: whether the text lets the coordinator
# archive the stream: its check prints nothing but `!!` lines for files that can
# be made again or are in `.toolbox/`. Here, only those in `.toolbox/` can.
gs_may_archive() {
  gs_archive_check "$1" "$2"
  [ "$GS_RC" -eq 0 ] && ! printf '%s' "$GS_OUT" | grep -v '^$' | grep -qv '^!! \.toolbox/'
}

test_streams_merge_in_turn() {
  gs_streams || return 1
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  git -C "$GS_B" mv README.md moved.md && gs_commit "$GS_B" "Stream b"
  printf 'mine\n' > "$GS_REPO/shared"

  gs_stream_merge "$GS_B" '**Merge,**' '5. Check that'
  assert_exit 0 "$GS_RC"
  assert_contains "$GS_OUT" $'README.md\nmoved.md' "the changed files, with both names of a moved one"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  assert_exit 0 "$GS_RC"

  gs_stream_merge "$GS_B" '5. Check that' '**A shared interface'
  [ "$GS_RC" -ne 0 ] || _fail "git merged a branch that main had moved past"
  assert_eq "Stream a" "$(git -C "$GS_REPO" log -1 --format=%s main)" "main after the refusal"
  gs_stream_merge "$GS_B" '2. Take in' '**A shared interface'
  assert_exit 0 "$GS_RC"
  assert_contains "$GS_OUT" $'\nREADME.md\nmoved.md\nmain\n' "only its own files, then the main checkout's branch"
  assert_eq $'Stream b\nStream a\nKickoff' "$(git -C "$GS_REPO" log -3 --format=%s main)" "main's history"
  assert_eq mine "$(cat "$GS_REPO/shared")" "an uncommitted edit in the main checkout"
}

test_stream_merge_never_overwrites_an_ignored_file() {
  gs_streams || return 1
  printf 'branch\n' > "$GS_A/local.cfg"
  git -C "$GS_A" add -f local.cfg && git -C "$GS_A" commit -q -m "Stream a"
  printf 'mine\n' > "$GS_REPO/local.cfg"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  [ "$GS_RC" -ne 0 ] || _fail "git didn't refuse"
  assert_eq mine "$(cat "$GS_REPO/local.cfg")" "the owner's ignored file"
}

test_waiting_stream_takes_main() {
  local commands show
  gs_streams || return 1
  printf 'b\n' > "$GS_B/b" && gs_commit "$GS_B" "Stream b"
  printf 'second\n' > "$GS_REPO/docs/build/coordination.md" && gs_commit "$GS_REPO" "A ruling"
  show=$(sed -n 's/.*`Rules: run \(git show .*\) and follow it`.*/\1/p' "$GS_COORDINATION")
  gs_run "$GS_B" "$show"
  assert_eq $'second\n' "$GS_OUT" "the coordination doc, from a worktree with an old copy"

  commands=$(gs_commands "$GS_COORDINATION" '**Start.**' '**Build**')
  gs_stream_work "$GS_A" "${commands%%$'\n'*}"
  assert_eq "$(git -C "$GS_REPO" rev-parse main)" "$(git -C "$GS_A" rev-parse HEAD)" "a stream with no commits"
  gs_stream_work "$GS_B" "${commands##*$'\n'}"
  assert_eq $'Stream b\nA ruling' "$(git -C "$GS_B" log -2 --format=%s)" "a stream with commits"
}

# Ending a stream deletes its worktree, and in Antigravity the branch it was given.
gs_unmerged_stream_ends() {
  gs_streams || return 1
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  gs_archive_check "$(git -C "$GS_A" branch --show-current)" "$GS_A"
  assert_contains "$GS_OUT" " Stream a" "what the check shows of the work"
  gs_end_stream "$GS_A" || return 1
  [ "$GS_RC" -ne 0 ] || _fail "git didn't refuse to delete the branch"
  assert_eq a "$(git -C "$GS_REPO" show "$GS_BRANCH:a")" "the unmerged work"
}

test_antigravity_stream_ended_early_keeps_its_work() { gs_antigravity gs_unmerged_stream_ends; }

gs_merged_stream_ends() {
  gs_streams || return 1
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  gs_archive_check "$(git -C "$GS_A" branch --show-current)" "$GS_A"
  assert_exit 0 "$GS_RC"
  assert_eq $'\n\n' "$GS_OUT" "what the two checks print"
  gs_end_stream "$GS_A" || return 1
  assert_exit 0 "$GS_RC"
  assert_no_file "$GS_A"
  assert_eq "" "$(git -C "$GS_REPO" branch --list "$GS_BRANCH")" "the branch"
  assert_eq a "$(cat "$GS_REPO/a")" "the merged work"
}

test_antigravity_merged_stream_leaves_only_its_work() { gs_antigravity gs_merged_stream_ends; }

# The spare of each wave likely has the same name.
gs_later_stream_takes_the_name() {
  local later earlier
  gs_streams || return 1
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  earlier=$(git -C "$GS_A" rev-parse HEAD)
  gs_stream a 2 || return 1
  later=$GS_STREAM
  printf 'later\n' > "$later/later" && gs_commit "$later" "Stream a, of wave 2"
  assert_eq "$earlier" "$(git -C "$GS_A" rev-parse HEAD)" "the earlier stream's work"
  gs_end_stream "$later" || return 1
  assert_eq later "$(git -C "$GS_REPO" show "$GS_BRANCH:later")" "the later stream's work"
}

test_antigravity_later_stream_takes_an_earlier_ones_name() { gs_antigravity gs_later_stream_takes_the_name; }

# gs_step_says_main <file> <text>: the step that first holds the text says to run
# in `<main checkout>`.
gs_step_says_main() {
  case $(gs_step_lines "$1" | grep -F -- "$2" | head -n 1) in
    main$'\t'*) ;;
    *) _fail "${1##*/}: the step that holds [$2] doesn't say to run in \`<main checkout>\`" ;;
  esac
}

# gs_text_commands <file>: what its text holds in bash blocks, line by line, and in
# backticks, each on a line.
gs_text_commands() {
  perl -0777 -ne '
    s{^ *```(\w*)\n(.*?)^ *```$}{
      if ($1 eq "bash") { (my $block = $2) =~ s/^ +//gm; print $block }
      "\n\n";
    }gmse;
    for (split /\n\s*\n/) {
      while (/`([^`]+)`/g) { (my $span = $1) =~ s/\s+/ /g; print "$span\n" }
    }' "$1"
}

# gs_strays <exceptions> <file>...: each command in the files that runs git, a
# script or codex, and goes neither to the worktree nor to the main checkout by
# its path, but the exceptions.
gs_strays() {
  local exceptions=$1 file commands=""
  shift
  for file in "$@"; do commands+=$(gs_text_commands "$file")$'\n'; done
  printf '%s' "$commands" | grep -v '^cd "<worktree>" && ' |
    sed 's/git -C "<main checkout>"/in-main-checkout/g' |
    grep -E '(^|[;&|] *)([A-Z_]+=[^ ]* +)*(git|review-prep|review-check|claude-review|codex)( |$)' |
    grep -vxF "$exceptions"
}

# A command that Antigravity runs from the main checkout could take the owner's work.
test_antigravity_commands_go_to_the_worktree() {
  local file commands="" exceptions
  gs_use "$ANTIGRAVITY"
  for file in "$GS_BUILD" "$GS_FULL_CHECK" "$GS_LANDING" "$GS_REVIEW" "$GS_CODEX"; do
    commands+=$(gs_text_commands "$file")$'\n'
  done
  assert_contains "$commands" $'\ncd "<worktree>" && git rebase "<base>"\n' "commands in blocks"
  assert_contains "$commands" $'\ncd "<worktree>" && git switch -c "<branch>"\n' "commands in backticks"
  assert_contains "$commands" $'\ncd "<worktree>" && review-check codex\n' "Codex's commands"
  # Making and listing worktrees, what the text forbids, and scripts it only names.
  exceptions='git check-ignore ".worktrees/<name>"
git worktree add ".worktrees/<name>" -b "<name>" HEAD
git worktree list
git worktree remove --force
git branch -D
review-prep
review-check
review-check codex
claude-review'
  assert_eq "" "$(gs_strays "$exceptions" "$GS_BUILD" "$GS_FULL_CHECK" "$GS_LANDING" "$GS_REVIEW" "$GS_CODEX")" \
    "commands that don't go to the worktree"
}

# gs_unplain <rules file>: a line for each command on stdin that must leave
# Codex's sandbox, a git command that writes or a script that a rule names, and
# doesn't run alone or matches no prefix_rule of the file. Codex matches a rule
# only against a plain command, and a quoted script path never.
gs_unplain() {
  perl -MText::ParseWords=shellwords -e '
    open my $in, "<", $ARGV[0] or die "$ARGV[0]: $!\n";
    my @rules = grep { @$_ } map { [/^prefix_rule\(pattern=\[(.*?)\]/ ? $1 =~ /"((?:[^"\\]|\\.)*)"/g : ()] } <$in>;
    our %reads = map { $_ => 1 } qw(status log diff show rev-parse for-each-ref check-ignore merge-base cherry);
    while (my $command = <STDIN>) {
      chomp $command;
      my $script = $command =~ m{\b(review-check|claude-review|agy-review)\b};
      my $writes = grep { writes($_) } $command =~ /((?:"(?:[^"\\]|\\.)*"|\x27[^\x27]*\x27|[^;&|"\x27])+)/g;
      next unless $script || $writes;
      (my $bare = $command) =~ s/"(?:[^"\\]|\\.)*"|\x27[^\x27]*\x27//g;
      $bare =~ s/<[a-z][a-z ]*>//g;
      my $why = $command =~ /^cd\b/ ? "starts with cd"
        : $command =~ /\bgit -C\b/ ? "runs git -C"
        : $command =~ /^[A-Za-z_][A-Za-z0-9_]*=/ ? "sets the environment"
        : $command =~ /["\x27]<plugin>/ ? "quotes its script path"
        : $command =~ /\$\(|`/ ? "runs \$(...)"
        : $bare =~ /[<>]/ ? "has a redirect"
        : $bare =~ /&&|\|\||[;|&]/ ? "is joined to another"
        : "";
      unless ($why) {
        my @words = shellwords($command);
        $why = "matches no rule" unless grep {
          my @rule = @$_;
          @rule <= @words && !grep { $rule[$_] ne $words[$_] } 0 .. $#rule;
        } @rules;
      }
      print "$why: $command\n" if $why;
    }
    # Whether a part of a joined command runs git, and writes.
    sub writes {
      return 0 unless $_[0] =~ /^\s*(?:env\s+)?(?:[A-Za-z_]\w*=\S*\s+)*git(?:\s+(.*))?$/;
      my @words = shellwords($1 // "");
      shift @words, shift @words while @words && $words[0] =~ /^-[Cc]$/;
      return 0 unless @words;
      my ($sub, $next) = @words;
      return !($reads{$sub} || ($sub =~ /^(worktree|stash)$/ && ($next // "") eq "list")
        || ($sub eq "worktree" && ($next // "") eq "prune" && grep { /^(-n|--dry-run)$/ } @words[2 .. $#words])
        || ($sub eq "branch" && grep { /^--(show-current|list)$/ } @words));
    }' "$1"
}

# gs_codex_rules: the rules that Codex's codex-rules prints, with <plugin> for the
# plugin's path, as the text names it.
gs_codex_rules() {
  local plugin="$TEST_TMP/plugin"
  ln -s "$CODEX" "$plugin" || return 1
  shopt -u patsub_replacement 2> /dev/null
  bash "$plugin/bin/codex-rules" | while IFS= read -r rule; do printf '%s\n' "${rule//"$plugin"/<plugin>}"; done
}

# A Codex command that writes outside the sandbox runs there only when a rule lets
# it, and a rule matches only a plain command.
test_codex_commands_that_leave_the_sandbox_are_plain_and_match_a_rule() {
  local file commands=""
  gs_codex_rules > "$TEST_TMP/rules" || return 1
  while IFS= read -r file; do
    commands+=$(gs_text_commands "$file")$'\n'
  done < <(find "$CODEX" -name '*.md' ! -path "$CODEX/README.md")
  assert_contains "$commands" $'\ngit merge --ff-only --no-overwrite-ignore "<branch>"\n' "a command in a block"
  assert_contains "$commands" $'\ngit switch -c "<branch>"\n' "a command in backticks"
  assert_contains "$commands" $'\n<plugin>/bin/claude-review --prompt "<prompt>"' "a script"
  assert_contains "$commands" $'\ngit -c core.editor=true rebase --continue\n' "the shell rule's example"
  # What the text forbids.
  assert_eq "" "$(printf '%s' "$commands" | grep -vxF 'git worktree remove --force
git branch -D' | gs_unplain "$TEST_TMP/rules")" "commands that no rule lets leave the sandbox"
}

test_plain_check_finds_each_fault() {
  printf '%s\n' 'prefix_rule(pattern=["git", "commit"], decision="allow")' \
    'prefix_rule(pattern=["git", "-c", "core.editor=true", "rebase", "--continue"], decision="allow")' \
    'prefix_rule(pattern=["<plugin>/bin/review-check"], decision="allow")' > "$TEST_TMP/rules"
  assert_eq 'starts with cd: cd "<worktree>" && git commit -m a
runs git -C: git -C "<main checkout>" commit -m a
sets the environment: GIT_EDITOR=true git commit
quotes its script path: "<plugin>/bin/review-check" claude
runs $(...): git commit -m "$(cat <message>)"
has a redirect: <plugin>/bin/review-check claude > "<folder>/log"
is joined to another: git commit -m a; git log
is joined to another: git add a && git commit -m a
matches no rule: git add a
matches no rule: git rebase --continue
matches no rule: <plugin>/bin/claude-review --check
is joined to another: git status --short && git commit -m a
is joined to another: git rev-parse HEAD; git stash push -m x
runs git -C: git -C "<worktree>" log -1 && git commit -m a
matches no rule: env GIT_EDITOR=true git commit
matches no rule: git worktree prune' "$(printf '%s\n' \
    'cd "<worktree>" && git commit -m a' 'git -C "<main checkout>" commit -m a' 'GIT_EDITOR=true git commit' \
    '"<plugin>/bin/review-check" claude' 'git commit -m "$(cat <message>)"' \
    '<plugin>/bin/review-check claude > "<folder>/log"' 'git commit -m a; git log' \
    'git add a && git commit -m a' 'git add a' 'git rebase --continue' '<plugin>/bin/claude-review --check' \
    'git commit -m "a; b > c"' 'git -c core.editor=true rebase --continue' '<plugin>/bin/review-check claude' \
    'git status --short' 'git -C "<worktree>" status' 'git worktree list' 'git stash list' \
    'git branch --show-current' 'git cherry main BRANCH' 'git worktree prune --dry-run' 'git worktree prune -n' \
    'git' "lockf -k <lock> <command>" \
    'git status --short && git commit -m a' 'git rev-parse HEAD; git stash push -m x' \
    'git -C "<worktree>" log -1 && git commit -m a' 'git status --short && git log -1' \
    'git commit -m "x && git status"' 'env GIT_EDITOR=true git commit' \
    'git worktree prune' | gs_unplain "$TEST_TMP/rules")" "the findings"
}

# An ignored file in the worktree outlives every command of a build, from the
# main checkout, until the landing removes the worktree.
gs_build_keeps_an_ignored_file() {
  gs_start || return 1
  printf 'local.db\n' >> "$GS_REPO/.git/info/exclude"
  printf 'data\n' > "$GS_TREE/local.db"
  PATH="$GS_PLUGIN/bin:$PATH"
  printf 'built\n' > "$GS_TREE/built" && gs_commit "$GS_TREE" "Task 1.1"
  printf 'half\n' > "$GS_TREE/half" && gs_commit "$GS_TREE" "Task 1.2"
  gs_set_aside HEAD
  assert_exit 0 "$GS_RC"
  gs_work "$(gs_command "$GS_BUILD" "${GS_CD}$(gs_named review-prep) branch")" ledger "$GS_LEDGER" \
    'commit before the fix' main
  assert_exit 0 "$GS_RC"
  gs_move_base || return 1
  gs_land_in_worktree
  assert_exit 0 "$GS_RC"
  assert_contains "$GS_OUT" "!! local.db" "what the landing shows"
  assert_eq data "$(cat "$GS_TREE/local.db")" "the worktree's ignored file"
  assert_eq "" "$(git -C "$GS_REPO" log --format=%s main | grep Task)" "main's history before the merge"
}

test_codex_build_keeps_an_ignored_file() { gs_codex gs_build_keeps_an_ignored_file; }

# A stream's commands, from the main checkout, keep the worktree's ignored file
# and the owner's uncommitted edit.
gs_stream_keeps_an_ignored_file() {
  gs_streams || return 1
  printf 'cache.db\n' >> "$GS_REPO/.git/info/exclude"
  printf 'data\n' > "$GS_A/cache.db"
  printf 'mine\n' > "$GS_REPO/shared"
  gs_stream_work "$GS_A" "$(gs_commands "$GS_COORDINATION" '**Start.**' '**Build**')"
  assert_exit 0 "$GS_RC"
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  assert_exit 0 "$GS_RC"
  assert_eq a "$(cat "$GS_REPO/a")" "the merged work"
  assert_eq data "$(cat "$GS_A/cache.db")" "the worktree's ignored file"
  assert_eq mine "$(cat "$GS_REPO/shared")" "the owner's uncommitted edit"
}

test_codex_stream_keeps_an_ignored_file() { gs_codex gs_stream_keeps_an_ignored_file; }

# Codex's app deletes an archived stream's worktree, dirty or not, ignored files
# and all, so only the text's check keeps its work. With
# status.showUntrackedFiles=no, git would hide a new file.
gs_stream_archived_only_with_nothing_to_lose() {
  local branch
  gs_streams || return 1
  branch=$(git -C "$GS_A" branch --show-current)
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  gs_stream_work "$GS_A" "$(gs_command "$GS_BUILD" "${GS_CD}mkdir -p \".toolbox/")" name "$branch"
  printf 'ledger\n' > "$GS_A/.toolbox/$branch/ledger.md"
  ! gs_may_archive "$branch" "$GS_A" || _fail "archived with unmerged work"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  assert_exit 0 "$GS_RC"
  git -C "$GS_REPO" config status.showUntrackedFiles no
  printf 'new\n' > "$GS_A/new"
  ! gs_may_archive "$branch" "$GS_A" || _fail "archived with an untracked file"
  rm "$GS_A/new"
  printf 'local.db\n' >> "$GS_REPO/.git/info/exclude"
  printf 'data\n' > "$GS_A/local.db"
  ! gs_may_archive "$branch" "$GS_A" || _fail "archived with an ignored file that can't be made again"
  rm "$GS_A/local.db"
  gs_may_archive "$branch" "$GS_A" || _fail "not archived with only its ledger in .toolbox/: [$GS_OUT]"
  gs_end_stream "$GS_A" || return 1
  assert_exit 0 "$GS_RC"
  assert_eq "" "$(git -C "$GS_REPO" branch --list "$branch")" "the branch"
}

test_codex_stream_archived_only_with_nothing_to_lose() { gs_codex gs_stream_archived_only_with_nothing_to_lose; }

# The app deletes the worktree's folder before git's record of it, and git
# refuses to delete the branch until it drops the record.
gs_branch_waits_until_git_drops_the_worktree() {
  gs_streams || return 1
  printf 'a\n' > "$GS_A/a" && gs_commit "$GS_A" "Stream a"
  gs_stream_merge "$GS_A" '**Merge,**' '**A shared interface'
  assert_exit 0 "$GS_RC"
  rm -rf "$GS_A"
  gs_worktree_shown "$GS_A" || _fail "the wait ended while git still lists the worktree"
  git -C "$GS_REPO" worktree prune
  ! gs_worktree_shown "$GS_A" || _fail "the wait goes on once neither shows the worktree"
}

test_codex_stream_branch_waits_until_git_drops_the_worktree() { gs_codex gs_branch_waits_until_git_drops_the_worktree; }

test_codex_stream_ended_early_keeps_its_work() { gs_codex gs_unmerged_stream_ends; }
test_codex_merged_stream_leaves_only_its_work() { gs_codex gs_merged_stream_ends; }
test_codex_later_stream_takes_an_earlier_ones_name() { gs_codex gs_later_stream_takes_the_name; }

# Each of these runs for Antigravity and Codex too.
for gs_test in worktree_starts_from_the_local_commit_and_is_ignored \
  worktree_never_replaces_a_branch full_check_runs_in_the_worktree failure_runs_where_the_work_started \
  review_prep_commands_in_the_text group_review_commands_in_the_text \
  review_command_for_a_fix_after_the_full_check outside_review_commands_in_the_text \
  codex_review_commands_in_the_text own_reviewer_messages_name_the_report \
  review_commands_for_a_parallel_plan_and_an_outline review_command_for_a_streams_follow_up \
  set_aside_keeps_all_work set_aside_with_nothing_to_stash set_aside_when_the_revert_conflicts \
  stacked_waves_branch_review_holds_only_its_own_wave landing_stacked_waves_on_a_moved_base \
  landing_on_a_moved_base landing_shows_what_the_worktree_still_holds landing_never_removes_uncommitted_work \
  landing_never_overwrites_the_main_checkout landing_when_the_base_moves_again \
  landing_checks_the_main_checkouts_branch landing_never_deletes_an_unmerged_branch \
  landing_from_inside_the_worktree landing_a_detached_worktree \
  build_in_a_detached_worktree_starts_from_its_branch detached_worktree_at_two_branches_or_none \
  stream_archive_check_shows_what_the_worktree_still_holds stream_archive_step_checks_before_it_archives \
  streams_merge_in_turn \
  stream_merge_never_overwrites_an_ignored_file waiting_stream_takes_main; do
  eval "test_antigravity_$gs_test() { gs_antigravity test_$gs_test; }"
  # Codex's plugin has no steps/codex.md: its third reviewer is Gemini.
  [ "$gs_test" = codex_review_commands_in_the_text ] ||
    eval "test_codex_$gs_test() { gs_codex test_$gs_test; }"
done
