# Tests that the commands in the plugin's text run without a permission prompt.
# Sourced by tests/emce-toolbox.test.sh.

# Claude Code 2.1.340 asks before it runs a group in braces or parentheses, a
# quoted $? and some variables, and a build has nobody to answer. Claude Code
# fills in ${CLAUDE_PLUGIN_ROOT} before a session reads the text.
test_commands_need_no_permission_prompt() {
  local commands found
  commands=$(cat "$REPO_ROOT"/{rules,habits}.md "$REPO_ROOT"/{contracts,harness,agents,steps,templates}/*.md \
    "$REPO_ROOT"/skills/*/SKILL.md |
    awk '/^ *```/ { code = !code && /```bash$/; next } code')
  assert_contains "$commands" "git worktree add" "the commands"
  found=$(printf '%s\n' "$commands" | grep -E '(^|[;&|]) *([{] |[(])|[$][A-Za-z_?]')
  assert_eq "" "$found" "commands with a group, a variable or \$?"
}
