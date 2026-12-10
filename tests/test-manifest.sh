# Tests for the manifests. Sourced by tests/emce-toolbox.test.sh.

test_marketplace_offers_the_plugin() {
  local name
  name=$(jq -r .name "$PLUGIN/.claude-plugin/plugin.json")
  assert_eq '{"ref":"claude-code","source":"url","url":"https://github.com/mchambliss/emce-toolbox.git"}' \
    "$(jq -cS --arg name "$name" '.plugins[] | select(.name == $name) | .source' "$REPO_ROOT/.claude-plugin/marketplace.json")" \
    "the source of the marketplace entry for $name"
}

test_both_plugins_have_the_same_name_and_version() {
  assert_eq "$(jq -r '.name, .version' "$PLUGIN/.claude-plugin/plugin.json")" \
    "$(jq -r '.name, .version' "$ANTIGRAVITY/plugin.json")" "Antigravity's name and version"
}
