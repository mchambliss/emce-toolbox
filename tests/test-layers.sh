# Tests that shared/ names nothing of one harness, and that the plugin's files
# reach who reads them. Sourced by tests/emce-toolbox.test.sh.

# Whole words, case-sensitive. A new term of one harness joins its list: a product
# that any plugin may name, or anything else. A word may be on the lists of two
# harnesses, and a plugin may name the words on its own.
LAYERS_CLAUDE_CODE_PRODUCTS=(Claude claude)
LAYERS_CLAUDE_CODE=(Opus opus Sonnet sonnet Haiku Fable
  EnterWorktree ExitWorktree SendMessage start_session run_in_background
  get_session get_usage archive_session PushNotification remoteControlState
  agy-review "Bash tool" "Edit tool" CLAUDE_PLUGIN_DATA CLAUDE_PROJECT_DIR
  user_config)
LAYERS_ANTIGRAVITY_PRODUCTS=(Antigravity antigravity agy Gemini gemini)
LAYERS_ANTIGRAVITY=(flash flash_lite
  pro invoke_subagent send_message define_subagent manage_subagents manage_task
  run_command read_file edit_file write_file search_web ask_question
  BypassSandbox WaitMsBeforeAsync NotificationTimeoutSeconds DurationSeconds TypeName
  TimerCondition IsDaemon "Terminal Sandbox"
  claude-review SUBAGENT-STOP always_on inheritCustomizations PreInvocation PLUGIN_ROOT
  conversationId rootConversationId "<plugin-root>" waiting_for_dependents
  lastStepTime)
LAYERS_CODEX_PRODUCTS=(Codex codex GPT)
LAYERS_CODEX=(agy-review spawn_agent followup_task wait_agent fork_turns agent_type reasoning_effort apply_patch
  write_stdin require_escalated CODEX_THREAD_ID additionalContextLimit "<plugin>"
  PLUGIN_ROOT claude-review PLUGIN_DATA codex-rules execpolicy workdir create_thread
  session_meta vscode
  wait_threads read_thread send_message_to_thread set_thread_archived get_usage_limits)
LAYERS_HARNESSES="claude-code antigravity codex"

# layers_words <harness>: its words but its products, one on each line.
layers_words() {
  case "$1" in
    claude-code) printf '%s\n' "${LAYERS_CLAUDE_CODE[@]}" ;;
    antigravity) printf '%s\n' "${LAYERS_ANTIGRAVITY[@]}" ;;
    codex) printf '%s\n' "${LAYERS_CODEX[@]}" ;;
  esac
}

# layers_label <harness>: its name in a finding.
layers_label() {
  case "$1" in
    claude-code) printf 'Claude Code' ;;
    antigravity) printf 'Antigravity' ;;
    codex) printf 'Codex' ;;
  esac
}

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

# layers_compile <word>...: a line of each word, a tab and its pattern.
layers_compile() {
  local word
  for word in "$@"; do
    printf '%s\t%s\n' "$word" "$(layers_pattern "$word")"
  done
}

# layers_names <file> <text> <harness> <compiled>: a line for each word of
# layers_compile's lines that the text holds.
layers_names() {
  local file=$1 text=$2 harness=$3 word pattern
  while IFS=$'\t' read -r word pattern; do
    [[ $text =~ $pattern ]] && printf '%s names %s, of %s\n' "$file" "$word" "$harness"
  done <<< "$4"
  return 0
}

# layers_text <root>: the plugin's text files there, but dotfiles.
layers_text() {
  (
    cd "$1" || exit
    for file in rules.md habits.md; do [ -f "$file" ] && printf '%s\n' "$file"; done
    find contracts harness agents skills steps templates rules -type f ! -name '.*' 2> /dev/null
  ) | LC_ALL=C sort
}

# layers_resolves <harness> <file> <form>: whether the plugin form resolves in that
# file. Only the startup text fills in @ROOT@, and Codex's holds its shell rule.
# Claude Code fills in CLAUDE_PLUGIN_ROOT in skill and agent text, and the other
# builds only in a skill's.
layers_resolves() {
  case "$1 $3 $2" in
    "codex @ROOT@ harness/shell.md") return 0 ;;
    *" "harness/* | *" "contracts/*) return 1 ;;
    *" @ROOT@ rules.md" | *" @ROOT@ habits.md" | *" CLAUDE_PLUGIN_ROOT skills/"* | \
      *" this file's folder steps/"* | *" this file's folder rules/"* | *" emce-toolbox: "*) return 0 ;;
  esac
  return 1
}

# layers_findings <shared folder> <plugin> <harness>: a line for each harness word
# in a shared file, even across a line break, and in the plugin, for frontmatter in
# rules, habits or a contract, and each plugin form where it doesn't resolve.
# Files in contracts/ and harness/ name no plugin file, but where a form resolves.
layers_findings() {
  local shared=$1 plugin=$2 harness=$3 file text word claude antigravity codex
  claude=$(layers_compile "${LAYERS_CLAUDE_CODE_PRODUCTS[@]}" "${LAYERS_CLAUDE_CODE[@]}")
  antigravity=$(layers_compile "${LAYERS_ANTIGRAVITY_PRODUCTS[@]}" "${LAYERS_ANTIGRAVITY[@]}")
  codex=$(layers_compile "${LAYERS_CODEX_PRODUCTS[@]}" "${LAYERS_CODEX[@]}")
  while IFS= read -r file; do
    text=$(tr -s '\n ' ' ' < "$shared/$file")
    layers_names "$file" "$text" "Claude Code" "$claude"
    layers_names "$file" "$text" "Antigravity" "$antigravity"
    layers_names "$file" "$text" "Codex" "$codex"
  done < <(layers_shared "$shared")
  while IFS= read -r file; do
    case "$file" in
      rules.md | habits.md | contracts/*)
        [ "$(head -n 1 "$plugin/$file")" != --- ] || printf '%s has frontmatter\n' "$file" ;;
    esac
    text=$(tr -s '\n ' ' ' < "$plugin/$file")
    for word in '@ROOT@' 'CLAUDE_PLUGIN_ROOT' "this file's folder" 'emce-toolbox:'; do
      case "$text" in *"$word"*) ;; *) continue ;; esac
      ! layers_resolves "$harness" "$file" "$word" || continue
      case "$file" in
        contracts/* | harness/*) printf '%s holds %s, and files there name no plugin file\n' "$file" "$word" ;;
        *) printf "%s holds %s, which doesn't resolve there\n" "$file" "$word" ;;
      esac
    done
  done < <(layers_text "$plugin")
}

# layers_foreign <plugin> <other harness> <word>...: a line for each of those words
# in the plugin's text or hooks.
layers_foreign() {
  local plugin=$1 harness=$2 file compiled
  shift 2
  compiled=$(layers_compile "$@")
  while IFS= read -r file; do
    layers_names "$file" "$(tr -s '\n ' ' ' < "$plugin/$file")" "$harness" "$compiled"
  done < <(
    layers_text "$plugin"
    cd "$plugin" && find hooks hooks.json -type f ! -name '.*' 2> /dev/null | LC_ALL=C sort
  )
}

# layers_not_own <plugin> <harness>: a line for each word in the plugin's text or
# hooks that another harness has, and the plugin's own doesn't.
layers_not_own() {
  local plugin=$1 own other words word
  own=$(layers_words "$2")
  for other in $LAYERS_HARNESSES; do
    [ "$other" != "$2" ] || continue
    words=()
    while IFS= read -r word; do
      printf '%s\n' "$own" | grep -qxF -- "$word" || words+=("$word")
    done < <(layers_words "$other")
    layers_foreign "$plugin" "$(layers_label "$other")" "${words[@]}"
  done
}

# layers_fail: fails the test for each line of stdin.
layers_fail() {
  local finding
  while IFS= read -r finding; do
    [ -z "$finding" ] || _fail "$finding"
  done
}

test_shared_files_name_nothing_of_one_harness() {
  local plugin
  assert_contains "$(layers_shared "$REPO_ROOT/shared")" "contracts/standard.md" "the shared files"
  assert_contains "$(layers_text "$PLUGIN")" "rules.md" "the text of $PLUGIN"
  layers_fail < <(layers_findings "$REPO_ROOT/shared" "$PLUGIN" claude-code)
  layers_fail < <(layers_findings "$REPO_ROOT/shared" "$ANTIGRAVITY" antigravity)
  layers_fail < <(layers_findings "$REPO_ROOT/shared" "$CODEX" codex)
}

# Antigravity's and Codex's builds write forms that only Claude Code fills in.
test_no_plugin_names_the_others_tools() {
  layers_fail < <(layers_not_own "$PLUGIN" claude-code)
  layers_fail < <(layers_not_own "$ANTIGRAVITY" antigravity)
  layers_fail < <(layers_foreign "$ANTIGRAVITY" "Claude Code" @ROOT@ CLAUDE_PLUGIN_ROOT emce-toolbox:)
  layers_fail < <(layers_not_own "$CODEX" codex)
  layers_fail < <(layers_foreign "$CODEX" "Claude Code" CLAUDE_PLUGIN_ROOT)
}

# layers_agent_names <plugin>: each name of the plugin's agents in its text, even
# across a line break.
layers_agent_names() {
  local file
  while IFS= read -r file; do
    tr -s '\n ' ' ' < "$1/$file" | grep -oE 'emce-toolbox:(builder|reviewer)' | sed "s|^|$file names |"
  done < <(layers_text "$1")
  return 0
}

# Codex has no plugin agents, so its forms name their files.
test_codex_names_no_agent() {
  layers_fail < <(layers_agent_names "$CODEX")
}

test_built_agents_start_with_their_settings_and_no_gap_is_left() {
  local plugin file
  for plugin in "$PLUGIN" "$ANTIGRAVITY" "$CODEX"; do
    for file in "$plugin"/agents/*.md; do
      assert_eq --- "$(head -n 1 "$file")" "the first line of $file"
    done
    while IFS= read -r file; do
      assert_not_contains "$(cat "$plugin/$file")" '{{' "a gap left in $file"
    done < <(layers_text "$plugin")
  done
}

# layers_reach <plugin> <file>...: each contract and harness file in the plugin
# reaches a reader, by those startup files or by its text.
layers_reach() {
  local plugin=$1 sources=() file
  shift
  for file in "$@" bin/review-prep; do sources+=("$plugin/$file"); done
  while IFS= read -r file; do
    grep -qF -- "\`$file\`" "$REPO_ROOT/AGENTS.md" || _fail "AGENTS.md doesn't say who gets $file"
    cat "${sources[@]}" "$plugin"/skills/*/SKILL.md "$plugin"/{agents,steps,templates}/*.md |
      grep -qF -- "$file" || _fail "nothing in $plugin gives $file to a reader"
  done < <(cd "$plugin" && find contracts harness -type f ! -name '.*' | LC_ALL=C sort)
}

test_each_contract_and_harness_file_reaches_a_reader() {
  layers_reach "$PLUGIN" hooks/session-start hooks/hooks.json
  layers_reach "$ANTIGRAVITY" rules/AGENTS.md
  layers_reach "$CODEX" hooks/session-start hooks/agent-start hooks/hooks.json
}

# layers_takers <root>: a line for each file in its common/ that fewer than two
# harnesses take, by the takes in each harness's build.toml.
layers_takers() {
  local root=$1 path harness taken="" count
  for harness in "$root"/*/plugin; do
    harness=${harness%/plugin}
    [ -f "$harness/build.toml" ] || continue
    taken+=$(toml_json "$harness/build.toml" | jq -r '.takes // [] | unique[]')$'\n'
  done
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    count=$(printf '%s' "$taken" | grep -cxF -- "$path")
    [ "$count" -ge 2 ] || printf 'common/%s is taken by %s harness(es)\n' "$path" "$count"
  done < <(layers_shared "$root/common")
}

test_each_common_file_has_two_takers() {
  assert_contains "$(layers_shared "$REPO_ROOT/common")" "harness/worktree.md" "the common files"
  layers_fail < <(layers_takers "$REPO_ROOT")
}

test_layers_check_finds_a_common_file_with_one_taker() {
  local root="$TEST_TMP/repo"
  mkdir -p "$root/common/gaps" "$root/one/plugin" "$root/two/plugin" "$root/three/plugin" "$root/shared" || return 1
  printf 'x\n' | tee "$root/common/both.md" "$root/common/once.md" "$root/common/twice.md" > "$root/common/gaps/none.md"
  printf '%s\n' "takes = ['both.md', 'once.md', 'twice.md', 'twice.md']" > "$root/one/build.toml"
  printf '%s\n' "takes = ['both.md']" > "$root/two/build.toml"
  printf '%s\n' "takes = ['once.md ']" > "$root/three/build.toml"
  printf '%s\n' "takes = ['both.md', 'once.md']" > "$root/shared/build.toml"
  assert_eq "common/gaps/none.md is taken by 0 harness(es)
common/once.md is taken by 1 harness(es)
common/twice.md is taken by 1 harness(es)" "$(layers_takers "$root")" "the findings"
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
agents/a.md holds CLAUDE_PLUGIN_ROOT, which doesn't resolve there
agents/a.md holds this file's folder, which doesn't resolve there
contracts/front.md has frontmatter
contracts/paths.md holds CLAUDE_PLUGIN_ROOT, and files there name no plugin file
harness/shell.md holds @ROOT@, and files there name no plugin file
harness/shell.md holds this file's folder, and files there name no plugin file
harness/shell.md holds emce-toolbox:, and files there name no plugin file
skills/s/SKILL.md holds @ROOT@, which doesn't resolve there
steps/other.md holds @ROOT@, which doesn't resolve there
steps/other.md holds CLAUDE_PLUGIN_ROOT, which doesn't resolve there
templates/t.md holds this file's folder, which doesn't resolve there" "$(layers_findings "$shared" "$plugin" claude-code)" "the findings"
  assert_not_contains "$(layers_findings "$shared" "$plugin" codex)" "harness/shell.md holds @ROOT@" \
    "a finding of @ROOT@ in Codex's shell rule"
  assert_contains "$(layers_findings "$shared" "$plugin" codex)" "steps/other.md holds @ROOT@" \
    "a finding of @ROOT@ in Codex's steps"
}

test_layers_check_finds_the_others_tools() {
  local plugin="$TEST_TMP/plugin"
  mkdir -p "$plugin/rules" "$plugin/hooks" "$plugin/bin" || return 1
  printf 'Claude runs it, after ExitWorktree.\n' > "$plugin/rules/AGENTS.md"
  printf 'Load `emce-toolbox:build` with the Bash\n  tool.\n' > "$plugin/hooks/compacted"
  printf '{"command": "SendMessage"}\n' > "$plugin/hooks.json"
  printf 'ExitWorktree\n' | tee "$plugin/bin/run" > "$plugin/README.md"
  assert_eq "rules/AGENTS.md names ExitWorktree, of Claude Code
hooks.json names SendMessage, of Claude Code
hooks/compacted names Bash tool, of Claude Code
hooks/compacted names emce-toolbox:, of Claude Code" \
    "$(layers_foreign "$plugin" "Claude Code" "${LAYERS_CLAUDE_CODE[@]}" emce-toolbox:)" "the findings"
}

test_layers_check_finds_only_the_words_a_plugin_doesnt_own() {
  local plugin="$TEST_TMP/plugin"
  mkdir -p "$plugin/steps" || return 1
  printf 'Run claude-review with $PLUGIN_ROOT, then `spawn_agent`\nand Opus.\n' > "$plugin/steps/one.md"
  assert_eq "steps/one.md names Opus, of Claude Code
steps/one.md names spawn_agent, of Codex" "$(layers_not_own "$plugin" antigravity)" "Antigravity's findings"
  assert_eq "steps/one.md names Opus, of Claude Code" "$(layers_not_own "$plugin" codex)" "Codex's findings"
  assert_eq "steps/one.md names claude-review, of Antigravity
steps/one.md names PLUGIN_ROOT, of Antigravity
steps/one.md names spawn_agent, of Codex
steps/one.md names PLUGIN_ROOT, of Codex
steps/one.md names claude-review, of Codex" "$(layers_not_own "$plugin" claude-code)" "Claude Code's findings"
}

test_layers_check_finds_an_agent_name_across_a_line() {
  local plugin="$TEST_TMP/plugin"
  mkdir -p "$plugin/steps" || return 1
  printf 'Start the `emce-toolbox:reviewer`\n  agent, after `emce-toolbox:build`.\n' > "$plugin/steps/one.md"
  assert_eq "steps/one.md names emce-toolbox:reviewer" "$(layers_agent_names "$plugin")" "the findings"
}
