# hook.sh: shared output helpers for Antigravity hooks.

nothing() {
  printf '{}\n'
  exit 0
}

inject_message() {
  jq -nc --arg text "$1" '{injectSteps: [{systemMessage: {systemMessage: $text}}]}' 2> /dev/null || nothing
}
