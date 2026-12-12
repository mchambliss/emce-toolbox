## Working in a worktree

- `<worktree>` is the full path of the working tree you're working in. For a
  build, until it has landed, that is the build's worktree, never the main
  checkout. For anything else, it is what `git rev-parse --show-toplevel` prints.
