# Tests that what each plugin's text names exists. Sourced by
# tests/emce-toolbox.test.sh.

# nm_skills <plugin> <name>...: the plugin has a skill or an agent of each name.
nm_skills() {
  local plugin=$1 name file
  shift
  assert_contains " $* " " build " "names in the text of $plugin"
  for name in "$@"; do
    file="$plugin/skills/$name/SKILL.md"
    [ -f "$file" ] || file="$plugin/agents/$name.md"
    assert_file "$file" || continue
    assert_eq "name: $name" "$(grep -m 1 '^name: ' "$file")" "the name in $file"
  done
}

# In Antigravity, a name has no prefix, so the word after it tells it apart.
test_every_skill_and_agent_the_text_names_exists() {
  local prefix
  prefix=$(jq -r .name "$PLUGIN/.claude-plugin/plugin.json")
  # shellcheck disable=SC2046 # each name is a word
  nm_skills "$PLUGIN" $(plugin_text "$PLUGIN" | grep -oE "$prefix:[a-z][a-z-]*" | cut -d : -f 2 | sort -u)
  # shellcheck disable=SC2046
  nm_skills "$ANTIGRAVITY" $(plugin_text "$ANTIGRAVITY" | tr -s '\n ' ' ' |
    grep -oE '`[a-z][a-z-]*` (skill|agent)' | cut -d '`' -f 2 | sort -u)
  # shellcheck disable=SC2046
  nm_skills "$CODEX" $(plugin_text "$CODEX" | grep -oE "$prefix:[a-z][a-z-]*" | cut -d : -f 2 | sort -u)
}

# nm_paths <before> <after>: each path on stdin between the two patterns, even
# where the text breaks the line.
nm_paths() {
  tr -s '\n ' ' ' | grep -oE "$1[A-Za-z0-9_./-]+$2" | sed -E "s#^$1##; s#$2\$##; s#[.]\$##"
}

# nm_files <plugin> <rules pattern> <skills pattern>: every plugin file its text
# names exists. The patterns are what a path starts with in its rules and in its
# skills. Sets NM_STEPS, the files that its steps name.
nm_files() {
  local plugin=$1 named file path
  named=$(cat "$plugin"/{rules,habits}.md | nm_paths "$2" '')
  assert_contains "$named" "steps/parallel.md" "files the rules name"
  for path in $named; do assert_file "$plugin/$path"; done

  named=$(cat "$plugin"/skills/*/SKILL.md | nm_paths "$3" '')
  assert_contains "$named" "steps/review.md" "files the skills name"
  for path in $named; do assert_file "$plugin/$path"; done

  NM_STEPS=" "
  for file in "$plugin"/steps/*.md; do
    for path in $(nm_paths '`' "\`, (in|from) this file's folder" < "$file") \
      $(nm_paths '`' "\` and \`[A-Za-z0-9_./-]+\`, (in|from) this file's folder" < "$file"); do
      NM_STEPS+="$path "
      assert_file "${file%/*}/$path"
    done
  done
  assert_contains "$NM_STEPS" " ../contracts/findings.md " "files the steps name"
  assert_contains "$NM_STEPS" " review.md " "files the steps name in their own folder"
  assert_contains "$NM_STEPS" " ../templates/stream-start.md " "templates the steps name"
  assert_contains "$NM_STEPS" " ../contracts/spec.md " "the first of two files the steps name together"
}

test_every_file_the_text_names_exists() {
  nm_files "$PLUGIN" '@ROOT@/' '[$][{]CLAUDE_PLUGIN_ROOT[}]/'
  nm_files "$ANTIGRAVITY" '[.][.]/' '[.][.]/[.][.]/'
  nm_files "$CODEX" '@ROOT@/' '[.][.]/[.][.]/'
}

# Codex's text names a file anywhere as <plugin>/<path>.
test_every_file_codex_names_by_the_plugins_path_exists() {
  local named path
  named=$(plugin_text "$CODEX" | nm_paths '<plugin>/' '')
  assert_contains "$named" "agents/reviewer.md" "files named by the plugin's path"
  assert_contains "$named" "bin/review-prep" "scripts named by the plugin's path"
  for path in $named; do assert_file "$CODEX/$path"; done
}

# A gap can hold a whole row of a table, and have an empty fill.
test_no_row_of_the_parallel_tables_is_empty() {
  local plugin
  for plugin in "$PLUGIN" "$ANTIGRAVITY" "$CODEX"; do
    assert_eq "" "$(awk '
      /^ *\|[ |]*$/ { print "line " NR " is an empty row" }
      /^ *\|/ { if (row && blank) print "a blank line splits the table at line " NR; row = 1; blank = 0; rows++; next }
      /^ *$/ { blank = 1; next }
      { row = 0; blank = 0 }
      END { if (!rows) print "no tables" }' "$plugin/steps/parallel.md")" "the tables in $plugin"
  done
}

test_antigravity_includes_the_startup_text() {
  local rules="$ANTIGRAVITY/rules" included path
  included=$(sed -n 's/^@\[.*\](\(.*\))$/\1/p' "$rules/AGENTS.md")
  assert_eq "../rules.md
../harness/rules.md
../harness/shell.md
../harness/worktree.md
../habits.md
../contracts/standard.md" "$included" "the files included"
  for path in $included; do assert_file "$rules/$path"; done
}

# nm_scripts <plugin>: the script names at the start of each command in its text,
# after "block" or "backticks" for where they are, and after "path" those it names
# by the plugin's path, quoted or not, as Codex's does. A script has a hyphen in its name, and no
# other command in the text has one.
nm_scripts() {
  local text
  text=$(plugin_text "$1")
  {
    printf '%s\n' "$text" | awk '
      /^ *```/ { code = !code && /```bash$/; next }
      code {
        n = split($0, commands, "&&")
        for (i = 1; i <= n; i++) { split(commands[i], words, " "); print "block", words[1] }
      }'
    printf '%s\n' "$text" | grep -oE '`([^`]*&& )?[a-z]+(-[a-z]+)+[` ]' |
      sed -E 's/[` ]$//; s/^.*(`|&& )/backticks /'
    printf '%s\n' "$text" | grep -oE '<plugin>/bin/[a-z]+(-[a-z]+)+' | sed -E 's/^<plugin>.bin./path /'
  } | grep -E ' [a-z]+(-[a-z]+)+$' | grep -vE ' (must|should)-fix$' | sort -u
}

# nm_has_scripts <plugin> <line>...: its text names scripts as those lines say,
# and every script that it names exists.
nm_has_scripts() {
  local plugin=$1 names name line
  shift
  names=$(nm_scripts "$plugin")
  for line in "$@"; do assert_contains "$names" "$line" "scripts in the text of $plugin"; done
  for name in $(printf '%s\n' "$names" | sed 's/.* //' | sort -u); do
    [ -x "$plugin/bin/$name" ] || _fail "the text names $name, and $plugin/bin/ has no such script"
  done
}

test_every_script_the_text_names_exists() {
  nm_has_scripts "$PLUGIN" "block agy-review" "backticks build-status" "backticks review-prep"
  nm_has_scripts "$ANTIGRAVITY" "block claude-review" "backticks build-status" "backticks review-prep"
  nm_has_scripts "$CODEX" "path claude-review" "path agy-review" "path build-status" "path review-prep"
}

# Codex puts no plugin's scripts on the path.
test_codex_runs_each_script_by_its_path() {
  assert_eq "" "$(nm_scripts "$CODEX" | grep '^block ')" "scripts that Codex's commands run by name"
}

test_every_skill_has_its_folders_name_and_machine_cleanup_description_is_short() {
  local plugin dir folder file desc count
  for plugin in "$PLUGIN" "$ANTIGRAVITY" "$CODEX"; do
    for dir in "$plugin"/skills/*/; do
      folder=${dir%/}
      folder=${folder##*/}
      file="${dir}SKILL.md"
      assert_file "$file" || continue
      assert_eq "name: $folder" \
        "$(awk '/^---$/ { n++; next } n == 1 && /^name: / { print; exit }' "$file")" \
        "the name in $file"
    done
    file="$plugin/skills/machine-cleanup/SKILL.md"
    assert_file "$file" || continue
    desc=$(awk '
      /^---$/ { n++; next }
      n == 1 && /^description:/ { sub(/^description:[ \t]*/, ""); d = $0; in_d = 1; next }
      n == 1 && in_d && /^[ \t]/ { sub(/^[ \t]+/, ""); d = (d ? d " " : "") $0; next }
      n == 1 && in_d { in_d = 0 }
      END { printf "%s", d }
    ' "$file")
    [ -n "$desc" ] || { _fail "no description in $file"; continue; }
    count=$(printf '%s' "$desc" | wc -m | tr -d ' ')
    [ "$count" -le 300 ] || _fail "description in $file has $count characters, over 300"
  done
}
