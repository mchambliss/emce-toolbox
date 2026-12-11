# codex-check.sh: codex_check, for a review-check. Source lib/outside-review.sh
# first, for result.

# codex_check: fails unless Codex is installed and signed in.
codex_check() {
  command -v codex > /dev/null 2>&1 || result 'fail codex not installed'
  codex login status < /dev/null > /dev/null 2>&1 || result 'fail not signed in to codex: run codex login'
}
