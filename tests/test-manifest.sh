# Tests for the manifests. Sourced by tests/emce-toolbox.test.sh.

test_marketplace_offers_the_plugin() {
  local name
  name=$(jq -r .name "$PLUGIN/.claude-plugin/plugin.json")
  assert_eq '{"ref":"claude-code","source":"url","url":"https://github.com/mchambliss/emce-toolbox.git"}' \
    "$(jq -cS --arg name "$name" '.plugins[] | select(.name == $name) | .source' "$REPO_ROOT/.claude-plugin/marketplace.json")" \
    "the source of the marketplace entry for $name"
}
