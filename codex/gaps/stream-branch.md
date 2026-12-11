 Every stream, the spare too, first makes its own worktree from the main
checkout, with `git worktree add ".worktrees/wave-<n>-<stream>" -b "wave-<n>-<stream>" main`,
and works only there. That folder is its `<worktree>`.
