To archive it, kill it with `manage_subagents`. That returns before
   Antigravity deletes the worktree, so wait until `<worktree>` is gone. Then run
   `git worktree prune` and `git branch -d "<branch>"`, never `-D`. Archive it
   only if
