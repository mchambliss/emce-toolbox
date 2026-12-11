## Working in a worktree

- Every command starts in your session's own folder. Start one that belongs
  elsewhere with `cd "<worktree>" && `, your own commands too.
- `<worktree>` is the full path of the working tree you're working in. For a
  build, until it has landed, that is the build's worktree, never the main
  checkout. For anything else, it is what `git rev-parse --show-toplevel` prints.
- Put `GIT_EDITOR=true` before a git command that would open an editor, such as
  `GIT_EDITOR=true git rebase --continue`.
