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
}

# nm_paths <before> <after>: each path on stdin between the two patterns, even
# where the text breaks the line.
nm_paths() {
  tr -s '\n ' ' ' | grep -oE "$1[A-Za-z0-9_./-]+$2" | sed -E "s#^$1##; s#$2\$##; s#[.]\$##"
}

# nm_file <plugin> <path>: the plugin has the file. Antigravity's gets these two
# in wave 3.
nm_file() {
  case "$1/$2" in "$ANTIGRAVITY/steps/parallel.md" | "$ANTIGRAVITY/steps/codex.md") return 0 ;; esac
  assert_file "$1/$2"
}

# nm_files <plugin> <rules pattern> <skills pattern>: every plugin file its text
# names exists. The patterns are what a path starts with in its rules and in its
# skills. Sets NM_STEPS, the files that its steps name.
nm_files() {
  local plugin=$1 named file path
  named=$(cat "$plugin"/{rules,habits}.md | nm_paths "$2" '')
  assert_contains "$named" "steps/parallel.md" "files the rules name"
  for path in $named; do nm_file "$plugin" "$path"; done

  named=$(cat "$plugin"/skills/*/SKILL.md | nm_paths "$3" '')
  assert_contains "$named" "steps/review.md" "files the skills name"
  for path in $named; do nm_file "$plugin" "$path"; done

  NM_STEPS=" "
  for file in "$plugin"/steps/*.md; do
    for path in $(nm_paths '`' "\`, (in|from) this file's folder" < "$file") \
      $(nm_paths '`' "\` and \`[A-Za-z0-9_./-]+\`, (in|from) this file's folder" < "$file"); do
      NM_STEPS+="$path "
      assert_file "${file%/*}/$path"
    done
  done
  assert_contains "$NM_STEPS" " ../contracts/findings.md " "files the steps name"
}

test_every_file_the_text_names_exists() {
  nm_files "$PLUGIN" '@ROOT@/' '[$][{]CLAUDE_PLUGIN_ROOT[}]/'
  assert_contains "$NM_STEPS" " review.md " "files the steps name in their own folder"
  assert_contains "$NM_STEPS" " ../templates/stream-start.md " "templates the steps name"
  assert_contains "$NM_STEPS" " ../contracts/spec.md " "the first of two files the steps name together"
  nm_files "$ANTIGRAVITY" '[.][.]/' '[.][.]/[.][.]/'
  assert_contains "$NM_STEPS" " findings.md " "files Antigravity's steps name in their own folder"
}

test_antigravity_includes_the_startup_text() {
  local rules="$ANTIGRAVITY/rules" included path
  included=$(sed -n 's/^@\[.*\](\(.*\))$/\1/p' "$rules/AGENTS.md")
  assert_eq "../rules.md
../harness/rules.md
../harness/shell.md
../habits.md
../contracts/standard.md" "$included" "the files included"
  for path in $included; do assert_file "$rules/$path"; done
}

# nm_scripts <plugin>: the script names at the start of each command in its text,
# after "block" or "backticks" for where they are. A script has a hyphen in its
# name, and no other command in the text has one.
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
  } | grep -E ' [a-z]+(-[a-z]+)+$' | grep -vE ' (must|should)-fix$' | sort -u
}

# nm_has_scripts <plugin> <outside review>: every script that its text names
# exists.
nm_has_scripts() {
  local names name
  names=$(nm_scripts "$1")
  assert_contains "$names" "block $2" "scripts in command blocks"
  assert_contains "$names" "backticks build-status" "scripts in backticks"
  assert_contains "$names" "backticks review-prep" "scripts in backticks that may follow another command"
  for name in $(printf '%s\n' "$names" | sed 's/.* //' | sort -u); do
    [ -x "$1/bin/$name" ] || _fail "the text names $name, and $1/bin/ has no such script"
  done
}

test_every_script_the_text_names_exists() {
  nm_has_scripts "$PLUGIN" agy-review
  nm_has_scripts "$ANTIGRAVITY" claude-review
}
