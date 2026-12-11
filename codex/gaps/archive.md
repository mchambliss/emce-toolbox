To archive it, run
   `git -C "<main checkout>" -c status.showUntrackedFiles=normal worktree remove "<worktree>"`
   and then `git -C "<main checkout>" branch -d "<branch>"`, never forcing either.
   Archive it only if
