# Tests that shared/ names nothing of one harness, and that the plugin's files
# reach who reads them. Sourced by tests/emce-toolbox.test.sh.

# Whole words, case-sensitive. A new term of one harness joins its list.
LAYERS_CLAUDE_CODE=(Claude claude Opus opus Sonnet sonnet Haiku Fable
  EnterWorktree ExitWorktree SendMessage start_session run_in_background
  agy-review "Bash tool" "Edit tool" CLAUDE_PLUGIN_DATA CLAUDE_PROJECT_DIR
  user_config)
LAYERS_ANTIGRAVITY=(Antigravity antigravity agy Gemini gemini flash flash_lite
  pro invoke_subagent send_message define_subagent manage_subagents manage_task
  run_command read_file edit_file write_file search_web ask_question
  BypassSandbox WaitMsBeforeAsync TypeName IsDaemon "Terminal Sandbox"
  SUBAGENT-STOP always_on inheritCustomizations PreInvocation PLUGIN_ROOT
  conversationId rootConversationId "<plugin-root>")

# layers_shared <shared folder>: each file that a build takes from it.
layers_shared() {
  (cd "$1" && find . ! -type d ! -name .DS_Store) | sed 's|^\./||' | LC_ALL=C sort
}

# layers_pattern <word>: a regex for the word whole. The boundary applies only
# beside a word character, so `<plugin-root>` matches after any character.
layers_pattern() {
  local left="" right=""
  case "$1" in [A-Za-z0-9_]*) left='(^|[^A-Za-z0-9_])' ;; esac
  case "$1" in *[A-Za-z0-9_]) right='([^A-Za-z0-9_]|$)' ;; esac
  printf '%s%s%s' "$left" "$(printf '%s' "$1" | sed 's/[]\\.[(){}*+?^$|]/\\&/g')" "$right"
}

# layers_names <file> <text> <harness> <word>...: a line for each word the text
# holds.
layers_names() {
  local file=$1 text=$2 harness=$3 word pattern
  shift 3
  for word in "$@"; do
    pattern=$(layers_pattern "$word")
    [[ $text =~ $pattern ]] && printf '%s names %s, of %s\n' "$file" "$word" "$harness"
  done
  return 0
}

# layers_text <root>: the plugin's text files there, but dotfiles.
layers_text() {
  (
    cd "$1" || exit
    for file in rules.md habits.md; do [ -f "$file" ] && printf '%s\n' "$file"; done
    find contracts harness agents skills steps templates -type f ! -name '.*' 2> /dev/null
  ) | LC_ALL=C sort
}

# layers_resolves <file> <form>: whether the plugin form resolves in that file.
# Only the session hook fills in @ROOT@, and Claude Code fills in
# CLAUDE_PLUGIN_ROOT only in skill and agent text.
layers_resolves() {
  case "$2 $1" in
    "@ROOT@ rules.md" | "@ROOT@ habits.md" | "CLAUDE_PLUGIN_ROOT skills/"* | "CLAUDE_PLUGIN_ROOT agents/"* | \
      "this file's folder steps/"* | "emce-toolbox: "*) return 0 ;;
  esac
  return 1
}

# layers_findings <shared folder> <plugin>: a line for each harness word in a
# shared file, even across a line break, and in the plugin, for frontmatter in
# rules, habits or a contract, and each plugin form where it doesn't resolve.
# Files in contracts/ and harness/ name no plugin file at all.
layers_findings() {
  local shared=$1 plugin=$2 file text word
  while IFS= read -r file; do
    text=$(tr -s '\n ' ' ' < "$shared/$file")
    layers_names "$file" "$text" "Claude Code" "${LAYERS_CLAUDE_CODE[@]}"
    layers_names "$file" "$text" "Antigravity" "${LAYERS_ANTIGRAVITY[@]}"
  done < <(layers_shared "$shared")
  while IFS= read -r file; do
    case "$file" in
      rules.md | habits.md | contracts/*)
        [ "$(head -n 1 "$plugin/$file")" != --- ] || printf '%s has frontmatter\n' "$file" ;;
    esac
    text=$(tr -s '\n ' ' ' < "$plugin/$file")
    for word in '@ROOT@' 'CLAUDE_PLUGIN_ROOT' "this file's folder" 'emce-toolbox:'; do
      case "$text" in *"$word"*) ;; *) continue ;; esac
      case "$file" in
        contracts/* | harness/*) printf '%s holds %s, and files there name no plugin file\n' "$file" "$word" ;;
        *) layers_resolves "$file" "$word" || printf "%s holds %s, which doesn't resolve there\n" "$file" "$word" ;;
      esac
    done
  done < <(layers_text "$plugin")
}

test_shared_files_name_nothing_of_one_harness() {
  local finding
  assert_contains "$(layers_shared "$REPO_ROOT/shared")" "contracts/standard.md" "the shared files"
  while IFS= read -r finding; do
    [ -n "$finding" ] && _fail "$finding"
  done < <(layers_findings "$REPO_ROOT/shared" "$PLUGIN")
}

test_built_agents_start_with_their_settings_and_no_gap_is_left() {
  local file
  for file in "$PLUGIN"/agents/*.md; do
    assert_eq --- "$(head -n 1 "$file")" "the first line of $file"
  done
  while IFS= read -r file; do
    assert_not_contains "$(cat "$PLUGIN/$file")" '{{' "a gap left in $file"
  done < <(layers_text "$PLUGIN")
}

test_each_contract_and_harness_file_reaches_a_reader() {
  local file
  while IFS= read -r file; do
    grep -qF -- "\`$file\`" "$REPO_ROOT/AGENTS.md" || _fail "AGENTS.md doesn't say who gets $file"
    cat "$PLUGIN"/hooks/session-start "$PLUGIN"/hooks/hooks.json "$PLUGIN"/bin/review-prep \
      "$PLUGIN"/skills/*/SKILL.md "$PLUGIN"/{agents,steps,templates}/*.md | grep -qF -- "$file" ||
      _fail "nothing gives $file to a reader"
  done < <(cd "$PLUGIN" && find contracts harness -type f ! -name '.*' | LC_ALL=C sort)
}

test_layers_check_finds_each_fault() {
  local shared="$TEST_TMP/shared" plugin="$TEST_TMP/plugin"
  LAYERS_CLAUDE_CODE+=('$ARGUMENTS' 'Task(')
  mkdir -p "$shared/contracts/deep" "$shared/bin" || return 1
  printf '#!/bin/bash\necho gemini\n' > "$shared/bin/run"
  printf 'Run it with the Bash\n  tool, as Task(x) with $ARGUMENTS. Read `@ROOT@/x`.\n' > "$shared/rules.md"
  printf 'Ask agy.\n' > "$shared/contracts/deep/form.md"
  printf -- '---\nname: x\n---\n\nText.\n' > "$shared/contracts/front.md"
  printf 'Read `${CLAUDE_PLUGIN_ROOT}/x` from <plugin-root>, not agyx or the pros.\n' \
    > "$shared/contracts/paths.md"
  printf 'Ask agy for `@ROOT@/x`.\n' > "$shared/contracts/.DS_Store"
  cp -R "$shared" "$plugin" && mkdir "$plugin/harness" "$plugin/steps" "$plugin/agents" "$plugin/templates" &&
    mkdir -p "$plugin/skills/s" || return 1
  printf "Claude reads \`@ROOT@/x\`, then \`y.md\` in this\n  file's folder, with \`emce-toolbox:build\`.\n" \
    > "$plugin/harness/shell.md"
  printf "Gemini reads \`@ROOT@/x\` and \`\${CLAUDE_PLUGIN_ROOT}/y\`, from this\n  file's folder.\n" \
    > "$plugin/steps/other.md"
  printf -- '---\nname: s\n---\n\nRead `${CLAUDE_PLUGIN_ROOT}/x`, `@ROOT@/y` and `emce-toolbox:build`.\n' \
    > "$plugin/skills/s/SKILL.md"
  printf "Read \`\${CLAUDE_PLUGIN_ROOT}/x\` and \`y.md\` in this file's folder.\n" > "$plugin/agents/a.md"
  printf "Fill @SPEC@ from \`y.md\` in this file's folder.\n" > "$plugin/templates/t.md"
  assert_eq "bin/run names gemini, of Antigravity
contracts/deep/form.md names agy, of Antigravity
contracts/paths.md names <plugin-root>, of Antigravity
rules.md names Bash tool, of Claude Code
rules.md names \$ARGUMENTS, of Claude Code
rules.md names Task(, of Claude Code
agents/a.md holds this file's folder, which doesn't resolve there
contracts/front.md has frontmatter
contracts/paths.md holds CLAUDE_PLUGIN_ROOT, and files there name no plugin file
harness/shell.md holds @ROOT@, and files there name no plugin file
harness/shell.md holds this file's folder, and files there name no plugin file
harness/shell.md holds emce-toolbox:, and files there name no plugin file
skills/s/SKILL.md holds @ROOT@, which doesn't resolve there
steps/other.md holds @ROOT@, which doesn't resolve there
steps/other.md holds CLAUDE_PLUGIN_ROOT, which doesn't resolve there
templates/t.md holds this file's folder, which doesn't resolve there" "$(layers_findings "$shared" "$plugin")" "the findings"
}
