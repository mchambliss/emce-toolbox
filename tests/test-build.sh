# Tests for `tools/build`. Sourced by tests/emce-toolbox.test.sh.

BD_USAGE='fail usage: tools/build <harness> [<out>]'

# bd_setup: BD_SRC, a stand-in source of two harnesses, with tools/build in it.
# Each harness has an empty build.toml.
bd_setup() {
  BD_SRC="$TEST_TMP/src"
  mkdir -p "$BD_SRC/tools" "$BD_SRC/two/plugin" || return 1
  cp "$REPO_ROOT/tools/build" "$BD_SRC/tools/" || return 1
  bd_write README.md 'About it.\n'
  bd_write LICENSE 'Terms.\n'
  bd_write shared/rules.md 'The rules.\n'
  bd_write one/plugin/hooks/hooks.json '{}\n'
  bd_write one/build.toml ''
  bd_write two/build.toml ''
}

# bd_write <path> <format>: writes a file of the source.
bd_write() {
  mkdir -p "$(dirname "$BD_SRC/$1")" && printf -- "$2" > "$BD_SRC/$1"
}

# bd_run <args>: runs the source's tools/build in TEST_TMP; sets BD_OUT, BD_RC.
bd_run() {
  BD_OUT=$(cd "$TEST_TMP" && "$BD_SRC/tools/build" "$@" 2>&1)
  BD_RC=$?
}

# bd_tree <folder>: everything in it.
bd_tree() {
  (cd "$1" && find . | LC_ALL=C sort)
}

# bd_refuses <lines> <args>: the build fails with those lines, and nothing is
# left or lost.
bd_refuses() {
  local lines=$1 before
  shift
  before=$(bd_tree "$TEST_TMP")
  bd_run "$@"
  assert_eq "$lines" "$BD_OUT" "build $*"
  assert_exit 1 "$BD_RC"
  assert_eq "$before" "$(bd_tree "$TEST_TMP")" "the files after build $*"
}

# bd_refuses_toml <file> <args>: the build fails with one line, the reader's
# message about that file, and nothing is left or lost.
bd_refuses_toml() {
  local file=$1 before
  shift
  before=$(bd_tree "$TEST_TMP")
  bd_run "$@"
  assert_eq "fail $file" "${BD_OUT%%:*}" "build $*"
  assert_eq 1 "$(printf '%s\n' "$BD_OUT" | wc -l | tr -d ' ')" "the lines of build $*"
  assert_exit 1 "$BD_RC"
  assert_eq "$before" "$(bd_tree "$TEST_TMP")" "the files after build $*"
}

test_build_holds_both_folders() {
  local path
  bd_setup || return 1
  bd_write shared/skills/deep/SKILL.md 'A skill.\n'
  bd_write shared/bin/run 'echo {{name}} $1\n'
  bd_write one/plugin/.claude-plugin/plugin.json '{"name": "one"}\n'
  bd_write one/plugin/bin/own.md 'Its own {{name}}.\n'
  bd_write two/plugin/other.md 'Another harness.\n'
  chmod +x "$BD_SRC/shared/bin/run" "$BD_SRC/one/plugin/bin/own.md" "$BD_SRC/shared/skills/deep/SKILL.md"
  touch "$BD_SRC/shared/.DS_Store" "$BD_SRC/one/plugin/bin/.DS_Store"
  bd_run one
  assert_eq "plugin=$BD_SRC/.build/one" "$BD_OUT" "the output"
  assert_exit 0 "$BD_RC"
  assert_eq ".
./.claude-plugin
./.claude-plugin/plugin.json
./LICENSE
./README.md
./bin
./bin/own.md
./bin/run
./hooks
./hooks/hooks.json
./rules.md
./skills
./skills/deep
./skills/deep/SKILL.md" "$(bd_tree "$BD_SRC/.build/one")" "the plugin's files"
  assert_eq 'About it.' "$(cat "$BD_SRC/.build/one/README.md")" "README.md"
  assert_eq 'The rules.' "$(cat "$BD_SRC/.build/one/rules.md")" "rules.md"
  assert_eq 'echo {{name}} $1' "$(cat "$BD_SRC/.build/one/bin/run")" "a shared file that isn't Markdown"
  assert_eq 'Its own {{name}}.' "$(cat "$BD_SRC/.build/one/bin/own.md")" "the harness's own Markdown"
  for path in bin/run bin/own.md skills/deep/SKILL.md; do
    [ -x "$BD_SRC/.build/one/$path" ] || _fail "$path isn't executable"
  done
  [ ! -x "$BD_SRC/.build/one/rules.md" ] || _fail "rules.md is executable"
}

test_build_replaces_only_its_own_build() {
  bd_setup || return 1
  bd_write .build/one/stale.md 'Old.\n'
  bd_write .build/two/kept.md 'Kept.\n'
  bd_run one
  assert_exit 0 "$BD_RC"
  assert_no_file "$BD_SRC/.build/one/stale.md"
  assert_file "$BD_SRC/.build/one/rules.md"
  assert_eq '.
..
one
two' "$(LC_ALL=C ls -a "$BD_SRC/.build")" "the builds"
  assert_file "$BD_SRC/.build/two/kept.md"
}

test_build_takes_out_from_where_it_runs() {
  bd_setup || return 1
  bd_run one 'new folder/my plugin'
  assert_eq "plugin=$TEST_TMP/new folder/my plugin" "$BD_OUT" "the output"
  assert_exit 0 "$BD_RC"
  assert_file "$TEST_TMP/new folder/my plugin/rules.md"
  assert_eq '.
..
my plugin' "$(LC_ALL=C ls -a "$TEST_TMP/new folder")" "the files beside it"
  assert_no_file "$BD_SRC/.build"
}

test_build_makes_a_new_out_that_ends_in_a_slash() {
  bd_setup || return 1
  bd_run one newdir/
  assert_eq "plugin=$TEST_TMP/newdir" "$BD_OUT" "the output"
  assert_exit 0 "$BD_RC"
  assert_file "$TEST_TMP/newdir/rules.md"
  assert_eq '.
..
newdir
src' "$(LC_ALL=C ls -a "$TEST_TMP")" "the files beside it"
}

test_build_refuses_an_out_that_exists() {
  local out
  bd_setup || return 1
  mkdir "$TEST_TMP/folder" || return 1
  printf 'Mine.\n' > "$TEST_TMP/file"
  ln -s "$TEST_TMP/nowhere" "$TEST_TMP/link" || return 1
  for out in folder folder/ file file/ link "$TEST_TMP/file"; do
    bd_refuses "fail $out exists" one "$out"
  done
  assert_eq 'Mine.' "$(cat "$TEST_TMP/file")" "the file there"
}

test_build_usage() {
  bd_setup || return 1
  mkdir "$BD_SRC/plugin" "$TEST_TMP/plugin" "$BD_SRC/empty" || return 1
  bd_write .build/one/kept.md 'Kept.\n'
  bd_refuses "$BD_USAGE"
  bd_refuses "$BD_USAGE" ''
  bd_refuses "$BD_USAGE" one ''
  bd_refuses "$BD_USAGE" one out extra
  bd_refuses "$BD_USAGE" three
  bd_refuses "$BD_USAGE" empty
  bd_refuses "$BD_USAGE" .
  bd_refuses "$BD_USAGE" ..
  bd_refuses "$BD_USAGE" ../src/one
}

test_build_refuses_a_file_in_both_folders() {
  bd_setup || return 1
  bd_write shared/steps/a.md 'Shared.\n'
  bd_write one/plugin/steps/a.md 'Its own.\n'
  bd_write one/plugin/rules.md 'Its own.\n'
  bd_refuses 'fail rules.md is in shared/ and one/plugin/
fail steps/a.md is in shared/ and one/plugin/' one
  bd_refuses 'fail rules.md is in shared/ and one/plugin/
fail steps/a.md is in shared/ and one/plugin/' one out
}

test_build_refuses_a_source_it_cannot_read() {
  bd_setup || return 1
  rm -r "$BD_SRC/shared" || return 1
  bd_refuses 'fail cannot read shared/' one out
}

# bd_built <path>: the built file's text, then a dot that keeps its line breaks.
bd_built() {
  cat "$TEST_TMP/out/$1" && printf .
}

test_build_fills_gaps_as_they_are() {
  bd_setup || return 1
  bd_write shared/rules.md 'Use {{tool}}, then {{a-2}}{{tool}}. Not {tool}.\n'
  cat > "$BD_SRC/gaps.toml" <<'TEXT'
[a-2]
one = 'no break'

[tool]
one = '''
`$HOME` & \1 \\n $& @x %s {{x}} {{tool}}
'''
TEXT
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq 'Use `$HOME` & \1 \\n $& @x %s {{x}} {{tool}}, then no break`$HOME` & \1 \\n $& @x %s {{x}} {{tool}}. Not {tool}.
.' "$(bd_built rules.md)" "rules.md"
}

test_build_indents_a_fill_of_several_lines() {
  bd_setup || return 1
  bd_write shared/rules.md '- One\n  - Do {{steps}} last.\n\t{{steps}}\n{{steps}}\n'
  cat > "$BD_SRC/gaps.toml" <<'TEXT'
[steps]
one = '''
a

  b
c
'''
TEXT
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq "$(printf -- '- One\n  - Do a\n\n    b\n  c last.\n\ta\n\n\t  b\n\tc\na\n\n  b\nc\n.')" \
    "$(bd_built rules.md)" "rules.md"
}

test_build_drops_a_line_left_empty() {
  bd_setup || return 1
  bd_write shared/rules.md 'Above.\n{{none}}\n  {{none}}\nIn {{none}} line.\n\nBelow.\n\t{{bare}}'
  printf '%s\n' '[bare]' "one = ''" '[none]' 'one = "\n"' > "$BD_SRC/gaps.toml"
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq 'Above.
In  line.

Below.
.' "$(bd_built rules.md)" "rules.md"
}

test_build_ends_lines_only_at_line_feeds() {
  bd_setup || return 1
  bd_write shared/rules.md 'one\r{{none}}\ntwo\f{{none}}\nthree\342\200\250{{none}}\n{{none}}\r\nfour\r  {{steps}}\n'
  printf '%s\n' '[none]' "one = ''" '[steps]' "one = '''" a b "'''" > "$BD_SRC/gaps.toml"
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq "$(printf 'one\r\ntwo\f\nthree\342\200\250\n\r\nfour\r  a\nb\n.')" "$(bd_built rules.md)" "rules.md"
}

test_build_counts_only_ascii_space_as_space() {
  bd_setup || return 1
  bd_write shared/rules.md '  - {{steps}}\n{{none}}\302\240\n'
  bd_write gaps.toml "[none]\none = ''\n[steps]\none = '''\na\n\302\240\nb\n'''\n"
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq "$(printf '  - a\n  \302\240\n  b\n\302\240\n.')" "$(bd_built rules.md)" "rules.md"
}

test_build_passes_other_bytes_through() {
  bd_setup || return 1
  bd_write shared/rules.md 'Caf\303\251 \342\200\224 \377 {{tool}}\n'
  bd_write gaps.toml "[tool]\none = 'na\303\257ve \342\200\224'\n"
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq "$(printf 'Caf\303\251 \342\200\224 \377 na\303\257ve \342\200\224\n.')" "$(bd_built rules.md)" "rules.md"
}

test_build_reports_files_in_byte_order_of_their_paths() {
  local path
  bd_setup || return 1
  for path in rules.md contracts/a.md b.md ab.md a/x.md a.md a-b.md; do
    bd_write "shared/$path" '{{x}}\n'
  done
  bd_refuses "fail one doesn't fill {{x}}, in shared/a-b.md
fail one doesn't fill {{x}}, in shared/a.md
fail one doesn't fill {{x}}, in shared/a/x.md
fail one doesn't fill {{x}}, in shared/ab.md
fail one doesn't fill {{x}}, in shared/b.md
fail one doesn't fill {{x}}, in shared/contracts/a.md
fail one doesn't fill {{x}}, in shared/rules.md" one out
}

test_build_refuses_gaps_and_fills_that_do_not_match() {
  bd_setup || return 1
  bd_write shared/rules.md '{{tool}} {{path}} {{tool}}\n{{used}}\n'
  bd_write shared/steps/a.md 'Run {{tool}}.\n'
  bd_write shared/bin/run '{{script}}\n'
  bd_write one/plugin/own.md '{{own}}\n'
  cat > "$BD_SRC/gaps.toml" <<'TEXT'
[used]
one = 'Used.'

[script]
one = 'Only a script names it.'

[own]
one = 'Only its own file names it.'

[tool]
two = 'Another harness.'
TEXT
  bd_refuses "fail one doesn't fill {{path}}, in shared/rules.md
fail one doesn't fill {{tool}}, in shared/rules.md
fail one doesn't fill {{tool}}, in shared/steps/a.md
fail gaps.toml fills {{own}} for one, whose text has no such gap
fail gaps.toml fills {{script}} for one, whose text has no such gap" one
  bd_write one/plugin/rules.md 'Its own.\n'
  bd_refuses "fail src exists
fail rules.md is in shared/ and one/plugin/
fail one doesn't fill {{path}}, in shared/rules.md
fail one doesn't fill {{tool}}, in shared/rules.md
fail one doesn't fill {{tool}}, in shared/steps/a.md
fail gaps.toml fills {{own}} for one, whose text has no such gap
fail gaps.toml fills {{script}} for one, whose text has no such gap" one src
}

test_build_fills_both_harnesses_of_a_pair() {
  bd_setup || return 1
  bd_write shared/rules.md 'Use [{{tool}}].\n'
  printf '%s\n' '[tool]' "\"one, two\" = ' a tool  '" > "$BD_SRC/gaps.toml"
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq 'Use [ a tool  ].' "$(cat "$TEST_TMP/out/rules.md")" "one's rules.md"
  bd_run two two-out
  assert_exit 0 "$BD_RC"
  assert_eq 'Use [ a tool  ].' "$(cat "$TEST_TMP/two-out/rules.md")" "two's rules.md"
}

test_build_refuses_a_gaps_toml_it_cannot_read() {
  local text
  bd_setup || return 1
  for text in 'tool = no\n' "[tool]\none = 'x'\none = 'y'\n" '[tool]\none = "\377"\n'; do
    bd_write gaps.toml "$text"
    bd_refuses_toml gaps.toml one out
    bd_refuses_toml gaps.toml two out
  done
}

test_build_refuses_a_gaps_toml_it_cannot_use() {
  local harness
  bd_setup || return 1
  mkdir "$BD_SRC/three" || return 1
  bd_write one/plugin/rules.md 'Its own.\n'
  cat > "$BD_SRC/gaps.toml" <<'TEXT'
Tool = 'x'
bare = 'x'

[empty]

[path]
one = 'a'
"one, three" = 'b'
"two,one" = 'c'
shared = 'd'

[tool]
two = 1
"two, two" = 'e'

[x_y]
one = 'f'
TEXT
  for harness in one two; do
    bd_refuses "fail src exists
fail gaps.toml: Tool isn't a gap name
fail gaps.toml: {{bare}} isn't a table of fills
fail gaps.toml: {{empty}} isn't a table of fills
fail gaps.toml names one twice for {{path}}
fail gaps.toml: {{path}} names three, which is no harness
fail gaps.toml: {{path}} names two,one, which is no harness
fail gaps.toml: {{path}} names shared, which is no harness
fail gaps.toml: {{tool}} for two isn't text
fail gaps.toml names two twice for {{tool}}
fail gaps.toml: x_y isn't a gap name" "$harness" src
  done
  printf "colour = 'red'\n" > "$BD_SRC/one/build.toml"
  printf '%s\n' '[tool]' "three = 'x'" > "$BD_SRC/gaps.toml"
  bd_refuses "fail one/build.toml has colour, which is none of branch, takes and forms
fail gaps.toml: {{tool}} names three, which is no harness" one out
}

test_build_without_gaps_toml_fills_none() {
  bd_setup || return 1
  bd_write shared/rules.md 'Use {{tool}}.\n'
  bd_refuses "fail one doesn't fill {{tool}}, in shared/rules.md" one out
}

test_build_writes_forms_before_gaps() {
  local path
  bd_setup || return 1
  cat > "$BD_SRC/shared/rules.md" <<'TEXT'
Read `${ROOT}/a` and ${ROOT}/b, not $ROOT/c. Use plug:go.
A a.c, an abc, an x1. {{tool}}
TEXT
  printf '%s\n' '[tool]' "one = 'Keeps \${ROOT}/ and plug:.'" > "$BD_SRC/gaps.toml"
  cat > "$BD_SRC/one/build.toml" <<'TEXT'
forms = [
  { from = '${ROOT}/', to = '../../' },
  { from = 'plug:', to = '' },
  { from = 'a.c', to = '$& \1 @x' },
  { from = 'x1', to = 'x2' },
  { from = 'x2', to = 'x3' },
]
TEXT
  printf "forms = [{ from = 'Read', to = 'Another harness' }]\n" > "$BD_SRC/two/build.toml"
  for path in README.md shared/bin/run one/plugin/own.md; do
    bd_write "$path" 'Keeps plug: too.\n'
  done
  bd_run one out
  assert_exit 0 "$BD_RC"
  assert_eq 'Read `../../a` and ../../b, not $ROOT/c. Use go.
A $& \1 @x, an abc, an x3. Keeps ${ROOT}/ and plug:.
.' "$(bd_built rules.md)" "rules.md"
  for path in README.md bin/run own.md; do
    assert_eq 'Keeps plug: too.' "$(cat "$TEST_TMP/out/$path")" "$path"
  done
}

test_build_refuses_a_form_that_matches_nothing() {
  local path
  bd_setup || return 1
  bd_write shared/rules.md 'Use plug:go and x1.\n'
  for path in README.md shared/bin/run one/plugin/own.md; do
    bd_write "$path" 'Only gone.\n'
  done
  bd_write common/steps/a.md 'Taken.\n'
  bd_write common/steps/b.md 'Untaken.\n'
  bd_write .build/one/kept.md 'Kept.\n'
  cat > "$BD_SRC/one/build.toml" <<'TEXT'
takes = ['steps/a.md']
forms = [
  { from = 'plug:', to = '' },
  { from = 'gone', to = 'here' },
  { from = 'x1', to = 'x2' },
  { from = 'x2', to = 'x3' },
  { from = 'x1', to = 'y' },
  { from = 'Taken', to = 'Kept' },
  { from = 'Untaken', to = 'Kept' },
]
TEXT
  bd_refuses "fail one/build.toml: form 2 matches nothing
fail one/build.toml: form 5 matches nothing
fail one/build.toml: form 7 matches nothing" one
  bd_refuses "fail one/build.toml: form 2 matches nothing
fail one/build.toml: form 5 matches nothing
fail one/build.toml: form 7 matches nothing" one new/out
  bd_write shared/steps/c.md '{{tool}}\n'
  bd_refuses "fail one doesn't fill {{tool}}, in shared/steps/c.md" one
}

test_build_refuses_a_form_that_breaks_a_gap() {
  bd_setup || return 1
  bd_write shared/rules.md 'Use {{tool}}.\n'
  printf '%s\n' '[tool]' "one = 'a tool'" > "$BD_SRC/gaps.toml"
  printf '%s\n' "forms = [{ from = 'tool', to = 'other' }]" > "$BD_SRC/one/build.toml"
  bd_refuses 'fail cannot fill the gaps in shared/rules.md' one new/out
  bd_refuses 'fail src exists' one src
}

test_build_needs_a_build_toml() {
  bd_setup || return 1
  rm "$BD_SRC/one/build.toml" || return 1
  bd_write one/plugin/rules.md 'Its own.\n'
  bd_refuses 'fail one has no build.toml' one out
  bd_refuses 'fail src exists
fail one has no build.toml' one src
}

test_build_refuses_a_build_toml_it_cannot_read() {
  local text
  bd_setup || return 1
  for text in 'forms = no\n' "a = 'x'\na = 'y'\n" 'branch = "\377"\n'; do
    bd_write one/build.toml "$text"
    bd_refuses_toml one/build.toml one out
  done
}

test_build_refuses_settings_it_cannot_use() {
  local text
  bd_setup || return 1
  bd_write one/plugin/rules.md 'Its own.\n'
  cat > "$BD_SRC/one/build.toml" <<'TEXT'
colour = 'red'
branch = 1
takes = ['steps/a.md', 2]
forms = [
  { from = 'a', to = 'b' },
  'a',
  { from = 'a' },
  { from = 'a', to = 'b', and = 'c' },
  { from = 1, to = 'b' },
  { from = "a\nb", to = 'b' },
  { from = 'a', to = "b\n" },
  { from = '', to = 'b' },
]
[forms-too]
TEXT
  bd_refuses "fail src exists
fail one/build.toml has colour, which is none of branch, takes and forms
fail one/build.toml has forms-too, which is none of branch, takes and forms
fail one/build.toml: branch isn't text
fail one/build.toml: takes isn't a list of text
fail one/build.toml: form 2 isn't a from and a to, each one line of text
fail one/build.toml: form 3 isn't a from and a to, each one line of text
fail one/build.toml: form 4 isn't a from and a to, each one line of text
fail one/build.toml: form 5 isn't a from and a to, each one line of text
fail one/build.toml: form 6 isn't a from and a to, each one line of text
fail one/build.toml: form 7 isn't a from and a to, each one line of text
fail one/build.toml: form 8 replaces nothing" one src
  for text in "takes = 'steps/a.md'" '[takes]' 'forms = 1' '[forms]' "forms = { from = 'a', to = 'b' }"; do
    printf '%s\n' "$text" > "$BD_SRC/one/build.toml"
    case $text in
      *takes*) bd_refuses "fail one/build.toml: takes isn't a list of text" one out ;;
      *) bd_refuses "fail one/build.toml: forms isn't a list" one out ;;
    esac
  done
}

test_build_refuses_braces_that_start_no_gap() {
  bd_setup || return 1
  bd_write shared/a.md 'Use {{Tool}} and {{ tool }}.\n{{\n'
  bd_write shared/b.md '{{tool}}\n{{{tool}}}\n'
  bd_write shared/c.md 'Only {{tool}}, {tool} and }}.\n'
  bd_write shared/bin/run 'echo {{ x }}\n'
  bd_write one/plugin/own.md '{{ x }}\n'
  printf '%s\n' '[tool]' "one = '{{ x }}'" > "$BD_SRC/gaps.toml"
  bd_refuses 'fail {{ starts no gap, in shared/a.md
fail {{ starts no gap, in shared/b.md' one out
  rm "$BD_SRC/gaps.toml"
  bd_refuses "fail {{ starts no gap, in shared/a.md
fail one doesn't fill {{tool}}, in shared/b.md
fail {{ starts no gap, in shared/b.md
fail one doesn't fill {{tool}}, in shared/c.md" one out
}

# The README.md at the top ships, so another can't vanish under it.
test_build_refuses_a_second_readme() {
  bd_setup || return 1
  bd_write shared/README.md 'About shared/.\n'
  bd_refuses 'fail cannot add README.md' one out
}

test_build_takes_files_from_common() {
  bd_setup || return 1
  bd_write shared/rules.md 'Use {{tool}}.\n'
  bd_write common/bin/run 'echo {{tool}} $1\n'
  bd_write common/steps/a.md 'Read ${ROOT}/a with {{tool}} and {{own}}.\n'
  bd_write common/steps/b.md 'Taken by no one, so {{never}} fails no build.\n'
  cat > "$BD_SRC/gaps.toml" <<'TEXT'
[own]
one = 'its own fill'

[tool]
one = 'the common tool'
two = 'its own tool'
TEXT
  chmod +x "$BD_SRC/common/bin/run"
  printf "%s\n" "forms = [{ from = '\${ROOT}/', to = '../../' }]" \
    "takes = ['steps/a.md', 'bin/run', 'steps/a.md']" > "$BD_SRC/one/build.toml"
  bd_run one out
  assert_eq "plugin=$TEST_TMP/out" "$BD_OUT" "the output"
  assert_exit 0 "$BD_RC"
  assert_eq ".
./LICENSE
./README.md
./bin
./bin/run
./hooks
./hooks/hooks.json
./rules.md
./steps
./steps/a.md" "$(bd_tree "$TEST_TMP/out")" "the plugin's files"
  assert_eq 'Use the common tool.
.' "$(bd_built rules.md)" "rules.md"
  assert_eq 'Read ../../a with the common tool and its own fill.
.' "$(bd_built steps/a.md)" "steps/a.md"
  assert_eq 'echo {{tool}} $1' "$(cat "$TEST_TMP/out/bin/run")" "a taken file that isn't Markdown"
  [ -x "$TEST_TMP/out/bin/run" ] || _fail "bin/run isn't executable"
  bd_run two two-out
  assert_exit 0 "$BD_RC"
  assert_eq ".
./LICENSE
./README.md
./rules.md" "$(bd_tree "$TEST_TMP/two-out")" "the files of a harness with no takes"
  assert_eq 'Use its own tool.' "$(cat "$TEST_TMP/two-out/rules.md")" "rules.md of a harness with no takes"
}

test_build_refuses_a_taken_file_common_lacks() {
  bd_setup || return 1
  bd_write common/bin/run 'echo\n'
  bd_write common/steps/a.md 'A step.\n'
  printf '%s\n' "takes = ['steps/a.md', 'bin', 'steps/gone.md', '../shared/rules.md', 'gaps/gone.md', 'steps/gone.md']" \
    > "$BD_SRC/one/build.toml"
  bd_refuses "fail one/build.toml takes ../shared/rules.md, which common/ doesn't hold
fail one/build.toml takes bin, which common/ doesn't hold
fail one/build.toml takes gaps/gone.md, which common/ doesn't hold
fail one/build.toml takes steps/gone.md, which common/ doesn't hold" one out
  rm -r "$BD_SRC/common" || return 1
  printf '%s\n' "takes = ['steps/a.md']" > "$BD_SRC/one/build.toml"
  bd_refuses "fail one/build.toml takes steps/a.md, which common/ doesn't hold" one out
}

test_build_refuses_a_taken_file_that_is_also_elsewhere() {
  bd_setup || return 1
  bd_write common/rules.md 'Common rules.\n'
  bd_write common/hooks/hooks.json '{}\n'
  bd_write common/steps/a.md 'A step.\n'
  bd_write two/plugin/steps/a.md 'Another harness.\n'
  printf '%s\n' "takes = ['rules.md', 'hooks/hooks.json', 'steps/a.md']" > "$BD_SRC/one/build.toml"
  bd_refuses 'fail hooks/hooks.json is in common/ and one/plugin/
fail rules.md is in common/ and shared/' one out
}

test_build_refuses_gaps_in_taken_markdown_that_do_not_match() {
  bd_setup || return 1
  bd_write common/steps/a.md 'Use {{tool}} and {{ x }}.\n'
  bd_write common/steps/b.md 'Use {{tool}}, then {{path}}.\n'
  bd_write common/bin/run 'echo {{ x }}\n'
  printf '%s\n' '[path]' "one = 'the path'" > "$BD_SRC/gaps.toml"
  printf '%s\n' "takes = ['steps/a.md', 'steps/b.md', 'bin/run']" > "$BD_SRC/one/build.toml"
  bd_refuses "fail one doesn't fill {{tool}}, in common/steps/a.md
fail {{ starts no gap, in common/steps/a.md
fail one doesn't fill {{tool}}, in common/steps/b.md" one out
}
