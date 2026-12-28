## Shell commands

- Every command starts in your session's own folder. Start one that belongs
  elsewhere with `cd "<worktree>" && `, your own commands too.
- Run these outside the sandbox: git commands that write, any other command that
  writes in `.git` or `~/.local/state/emce-toolbox`, `review-check`,
  `claude-review`, `codex` and `agy usage`.
- Watch a long test run by its notices, never by polling or `sleep`: start it
  with `NotificationTimeoutSeconds` 300 on `run_command`, and after each check
  that finds it still going, set a `schedule` timer with `DurationSeconds` 300 and
  `TimerCondition` set to the run's task id.
- Put `GIT_EDITOR=true` before a git command that would open an editor, such as
  `GIT_EDITOR=true git rebase --continue`.
