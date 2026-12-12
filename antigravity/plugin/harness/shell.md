## Shell commands

- Every command starts in your session's own folder. Start one that belongs
  elsewhere with `cd "<worktree>" && `, your own commands too.
- Run these outside the sandbox: git commands that write, any other command that
  writes in `.git` or `~/.local/state/emce-toolbox`, `review-check`,
  `claude-review`, `codex` and `agy usage`.
- Put `GIT_EDITOR=true` before a git command that would open an editor, such as
  `GIT_EDITOR=true git rebase --continue`.
