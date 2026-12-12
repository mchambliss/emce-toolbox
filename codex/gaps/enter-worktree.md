`<worktree>` is the new worktree's full path. Your session stays in its own
folder: name every file in the worktree by its full path, and run each of the
build's commands with `workdir` set to `<worktree>`, unless its step says to run
it in `<main checkout>`.
