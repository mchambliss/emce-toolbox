# The full check

Run it once everything is committed and no agent is running.

1. Send its output to a log, and read only what failed:

   ```bash
   {{in-worktree}}mkdir -p .toolbox && printf '*\n' > .toolbox/.gitignore
   {{in-worktree}}<full check> > .toolbox/checks.log 2>&1
   ```

   Give each command of a longer check its own redirect, with `>>` after the
   first.

2. Sort the failures:

   - One in a check that the plan added or changed is the plan's.
   - Run each other failing check alone, on this code. One that passes fails
     only under load, or after another test.
   - Run each that still fails alone on the commit the plan started from, which
     you were given with this file. One that fails there too was failing before
     the plan.
   - The rest are the plan's.

   Run them on that commit in a worktree of their own. Set it up as the
   project's docs say, and remove it after:

   ```bash
   {{in-worktree}}git worktree add --detach .toolbox/base <commit>
   {{in-worktree}}git -c status.showUntrackedFiles=normal worktree remove .toolbox/base
   ```
