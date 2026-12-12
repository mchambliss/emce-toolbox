# Tests for the manifests. Sourced by tests/emce-toolbox.test.sh.

test_marketplace_offers_the_plugin() {
  local name
  name=$(jq -r .name "$PLUGIN/.claude-plugin/plugin.json")
  assert_eq '{"ref":"claude-code","source":"url","url":"https://github.com/mchambliss/emce-toolbox.git"}' \
    "$(jq -cS --arg name "$name" '.plugins[] | select(.name == $name) | .source' "$REPO_ROOT/.claude-plugin/marketplace.json")" \
    "the source of the marketplace entry for $name"
}

test_all_three_plugins_have_the_same_name_and_version() {
  local claude_code
  claude_code=$(jq -r '.name, .version' "$PLUGIN/.claude-plugin/plugin.json")
  assert_contains "$claude_code" "emce-toolbox" "Claude Code's name"
  assert_eq "$claude_code" "$(jq -r '.name, .version' "$ANTIGRAVITY/plugin.json")" "Antigravity's name and version"
  assert_eq "$claude_code" "$(jq -r '.name, .version' "$CODEX/plugin.json")" "Codex's name and version"
}

# Codex finds the hooks only where the manifest names them, and the skills only
# where no field names them.
test_codex_manifest_names_its_hooks() {
  assert_eq './hooks/hooks.json' "$(jq -r '.extensions."com.openai".hooks' "$CODEX/plugin.json")" "the hooks"
  assert_eq false "$(jq 'has("skills")' "$CODEX/plugin.json")" "a skills field"
}

test_codex_marketplace_offers_the_plugin() {
  local file="$CODEX/.agents/plugins/marketplace.json"
  assert_eq emce-toolbox "$(jq -r .name "$file")" "the marketplace's name"
  assert_eq '[{"category":"Developer Tools","name":"emce-toolbox","policy":{"authentication":"ON_INSTALL","installation":"AVAILABLE"},"source":{"path":"./","source":"local"}}]' \
    "$(jq -cS .plugins "$file")" "the marketplace's plugins"
}
