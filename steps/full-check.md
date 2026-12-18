# The full check

Run it once everything is committed and no agent is running. At a pause, you're a
stream: run it in your own worktree, and before each run take what is new on
`main` by your Start rule.

1. Send its output to a log, and read only what failed:

   ```bash
   cd "<worktree>" && mkdir -p .toolbox && printf '*\n' > .toolbox/.gitignore
   cd "<worktree>" && <full check> > .toolbox/checks.log 2>&1
   ```

   Give each command of a longer check its own redirect, with `>>` after the
   first.

2. Sort the failures:

   - One in a check that the work added or changed is the work's.
   - Run each other failing check alone, on this code. One that passes isn't
     settled: it failed only in the full run, from load or from what another
     test left, and the work may have caused that.
   - Run each that still fails alone on the commit the work started from. One
     that fails there the same way was failing before the work.
   - The rest are the work's.

   At a pause, the coordinator gives you that commit. In a build, it is what this
   prints, where `<base>` is the branch the build lands on: the ledger's `Base:`,
   or for stacked waves, the first one's:

   ```bash
   cd "<worktree>" && git merge-base "<base>" HEAD
   ```

   Run the checks on that commit in a worktree of their own. Set it up as the one
   you're in: as the project's docs say, with the ignored files that
   `.worktreeinclude` names copied in. It holds nothing to keep, so remove it with
   `--force`:

   ```bash
   cd "<worktree>" && git worktree add --detach .toolbox/base <commit>
   cd "<worktree>" && git -c status.showUntrackedFiles=normal worktree remove --force .toolbox/base
   ```
