# Tests that what the plugin's text names exists. Sourced by
# tests/emce-toolbox.test.sh.

test_every_skill_and_agent_the_text_names_exists() {
  local plugin names name file
  plugin=$(jq -r .name "$REPO_ROOT/.claude-plugin/plugin.json")
  names=$(cd "$REPO_ROOT" &&
    grep -rhoE "$plugin:[a-z][a-z-]*" rules.md habits.md contracts harness agents skills steps templates | sort -u)
  assert_contains "$names" "$plugin:build" "names in the text"
  for name in $names; do
    name=${name#"$plugin:"}
    file="$REPO_ROOT/skills/$name/SKILL.md"
    [ -f "$file" ] || file="$REPO_ROOT/agents/$name.md"
    assert_file "$file" || continue
    assert_eq "name: $name" "$(grep -m 1 '^name: ' "$file")" "the name in $file"
  done
}

# nm_paths <before> <after>: each path on stdin between the two patterns, even
# where the text breaks the line.
nm_paths() {
  tr -s '\n ' ' ' | grep -oE "$1[A-Za-z0-9_./-]+$2" | sed -E "s#^$1##; s#$2\$##; s#[.]\$##"
}

test_every_file_the_text_names_exists() {
  local named file path
  named=$(cat "$REPO_ROOT"/{rules,habits}.md | nm_paths '@ROOT@/' '')
  assert_contains "$named" "steps/parallel.md" "files the rules name"
  for path in $named; do assert_file "$REPO_ROOT/$path"; done

  named=$(cat "$REPO_ROOT"/skills/*/SKILL.md |
    nm_paths '[$][{]CLAUDE_PLUGIN_ROOT[}]/' '')
  assert_contains "$named" "steps/review.md" "files the skills name"
  for path in $named; do assert_file "$REPO_ROOT/$path"; done

  named=""
  for file in "$REPO_ROOT"/steps/*.md; do
    for path in $(nm_paths '`' "\`, (in|from) this file's folder" < "$file") \
      $(nm_paths '`' "\` and \`[A-Za-z0-9_./-]+\`, (in|from) this file's folder" < "$file"); do
      named+="$path "
      assert_file "${file%/*}/$path"
    done
  done
  assert_contains " $named" " review.md " "files the steps name in their own folder"
  assert_contains "$named" "../templates/stream-start.md" "templates the steps name"
  assert_contains "$named" "../contracts/spec.md " "the first of two files the steps name together"
}

# The plugin's scripts all have a hyphen in their names. The other commands in its
# text have none.
test_every_script_the_text_names_exists() {
  local text names name
  text=$(cat "$REPO_ROOT"/{rules,habits}.md "$REPO_ROOT"/{contracts,harness,agents,steps,templates}/*.md \
    "$REPO_ROOT"/skills/*/SKILL.md)
  names=$(
    printf '%s\n' "$text" | awk '/^ *```/ { code = !code && /```bash$/; next } code { print "block", $1 }'
    printf '%s\n' "$text" | grep -oE '`[a-z]+(-[a-z]+)+[` ]' | tr -d '` ' | sed 's/^/backticks /'
  )
  names=$(printf '%s\n' "$names" | grep -E ' [a-z]+(-[a-z]+)+$' | grep -vE ' (must|should)-fix$' | sort -u)
  assert_contains "$names" "block agy-review" "scripts in command blocks"
  assert_contains "$names" "backticks build-status" "scripts in backticks"
  for name in $(printf '%s\n' "$names" | sed 's/.* //' | sort -u); do
    [ -x "$REPO_ROOT/bin/$name" ] || _fail "the text names $name, and bin/ has no such script"
  done
}
