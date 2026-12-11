## Shell commands

- `<plugin>` is `@ROOT@`. Run the plugin's scripts by their full path there,
  since Codex doesn't put them on your path.
- Run these outside the sandbox, with `require_escalated`: git commands that
  write, any other command that writes in `.git` or
  `~/.local/state/emce-toolbox`, `review-check` and `claude-review`.
