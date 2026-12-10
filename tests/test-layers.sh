# Tests that the harness-neutral files name nothing of one harness. Sourced by
# tests/emce-toolbox.test.sh.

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

# layers_files <root>: each path shared-files.txt lists there, with a path that
# ends in / standing for every file under it but dotfiles, such as .DS_Store.
layers_files() {
  local path
  while IFS= read -r path || [ -n "$path" ]; do
    case "$path" in
      '') ;;
      */) if [ -d "$1/$path" ]; then
            (cd "$1" && find "${path%/}" -type f ! -name '.*') | LC_ALL=C sort
          else
            printf '%s\n' "$path"
          fi ;;
      *) printf '%s\n' "$path" ;;
    esac
  done < "$1/shared-files.txt"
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

# layers_findings <root>: a line for each listed path that is missing, each
# harness word in a listed file, even across a line break, and each placeholder
# or path from its folder in contracts/ or harness/, whose files name no plugin
# file.
layers_findings() {
  local root=$1 file text word
  if [ ! -f "$root/shared-files.txt" ]; then
    printf 'shared-files.txt is missing\n'
    return
  fi
  while IFS= read -r file; do
    if [ ! -f "$root/$file" ]; then
      printf '%s is listed, and missing\n' "$file"
      continue
    fi
    text=$(tr -s '\n ' ' ' < "$root/$file")
    layers_names "$file" "$text" "Claude Code" "${LAYERS_CLAUDE_CODE[@]}"
    layers_names "$file" "$text" "Antigravity" "${LAYERS_ANTIGRAVITY[@]}"
  done < <(layers_files "$root")
  while IFS= read -r file; do
    text=$(tr -s '\n ' ' ' < "$root/$file")
    for word in '@ROOT@' 'CLAUDE_PLUGIN_ROOT' "this file's folder"; do
      case "$text" in
        *"$word"*) printf '%s holds %s, and files there name no plugin file\n' "$file" "$word" ;;
      esac
    done
  done < <(cd "$root" && find contracts harness -type f ! -name '.*' 2> /dev/null | LC_ALL=C sort)
}

test_neutral_files_name_nothing_of_one_harness() {
  local finding
  assert_contains "$(layers_files "$REPO_ROOT")" "contracts/standard.md" "the neutral files"
  while IFS= read -r finding; do
    [ -n "$finding" ] && _fail "$finding"
  done < <(layers_findings "$REPO_ROOT")
}

test_each_contract_and_harness_file_reaches_a_reader() {
  local file
  while IFS= read -r file; do
    grep -qF -- "\`$file\`" "$REPO_ROOT/AGENTS.md" || _fail "AGENTS.md doesn't say who gets $file"
    cat "$REPO_ROOT"/hooks/session-start "$REPO_ROOT"/hooks/hooks.json "$REPO_ROOT"/bin/review-prep \
      "$REPO_ROOT"/skills/*/SKILL.md "$REPO_ROOT"/{agents,steps,templates}/*.md | grep -qF -- "$file" ||
      _fail "nothing gives $file to a reader"
  done < <(cd "$REPO_ROOT" && find contracts harness -type f ! -name '.*' | LC_ALL=C sort)
}

test_layers_check_finds_each_fault() {
  local root="$TEST_TMP/plugin"
  LAYERS_CLAUDE_CODE+=('$ARGUMENTS' 'Task(')
  mkdir -p "$root/contracts/deep" "$root/harness" "$root/steps" || return 1
  printf 'rules.md\ncontracts/\nsteps/gone.md' > "$root/shared-files.txt"
  printf 'Run it with the Bash\n  tool, as Task(x) with $ARGUMENTS.\n' > "$root/rules.md"
  printf 'Ask agy.\n' > "$root/contracts/deep/form.md"
  printf 'Read `${CLAUDE_PLUGIN_ROOT}/x` from <plugin-root>, not agyx or the pros.\n' \
    > "$root/contracts/paths.md"
  printf "Claude reads \`@ROOT@/x\`, then \`y.md\` in this\n  file's folder.\n" > "$root/harness/shell.md"
  printf 'Gemini.\n' > "$root/steps/other.md"
  printf 'Ask agy for `@ROOT@/x`.\n' | tee "$root/contracts/.DS_Store" > "$root/harness/.DS_Store"
  assert_eq "rules.md names Bash tool, of Claude Code
rules.md names \$ARGUMENTS, of Claude Code
rules.md names Task(, of Claude Code
contracts/deep/form.md names agy, of Antigravity
contracts/paths.md names <plugin-root>, of Antigravity
steps/gone.md is listed, and missing
contracts/paths.md holds CLAUDE_PLUGIN_ROOT, and files there name no plugin file
harness/shell.md holds @ROOT@, and files there name no plugin file
harness/shell.md holds this file's folder, and files there name no plugin file" "$(layers_findings "$root")" "the findings"
}
