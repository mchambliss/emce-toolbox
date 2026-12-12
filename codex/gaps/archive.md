To archive it, call `set_thread_archived` on its chat. That
   returns before the app removes `<worktree>`, about a minute later, from disk
   and from `git worktree list`: wait until neither shows it. Then run
   `git branch -d "<branch>"` in `<main checkout>`, never `-D`. If either still
   shows it after 5 minutes, leave the branch, and note it in the checkpoint.
   Archive it only if
