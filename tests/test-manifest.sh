# Tests for the manifests. Sourced by tests/emce-toolbox.test.sh.

test_marketplace_offers_the_plugin() {
  assert_eq "$(jq -r .name "$REPO_ROOT/.claude-plugin/plugin.json")" \
    "$(jq -r '.plugins[] | select(.source == "./") | .name' "$REPO_ROOT/.claude-plugin/marketplace.json")" \
    "the marketplace entry's plugin name"
}
