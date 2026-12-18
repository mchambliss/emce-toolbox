# Landing

Ask one question: merge into the base branch now, or keep the branch? If another
wave follows, its outline is still a draft: say why, and ask whether it is approved.

The ledger, `.toolbox/*/progress.md` in the worktree, has the base branch, and
whether this build made the worktree.

Stacked waves share a worktree and land together. `<branch>` is the last wave's
branch, which holds them all, and `<base>` is the `Base:` of the first one's ledger.

## Merge

Only on the owner's yes. Run the commands one at a time, and go on only when each
one worked. `<main checkout>` is the first path that `git worktree list` prints.

1. In the worktree, `<worktree>`, the path that `git worktree list` gives for the build's branch, look for work
   that a merge would leave behind:

   ```bash
   cd "<worktree>" && git status --short --branch --ignored --untracked-files=normal
   ```

   - The first line names `<branch>`. If there is none, make one:
     `cd "<worktree>" && git switch -c "<branch>"`.
   - Commit what belongs to the build. Ask the owner about the rest.
   - `!!` marks an ignored file. Removing the worktree deletes it without a
     warning. Ask about any that can't be made again, except in `.toolbox/`.

2. Take in what is new on the base branch:

   ```bash
   cd "<worktree>" && git rebase "<base>"
   ```

   - For stacked waves, add `--update-refs`, so that each wave's branch moves too.
   - Unless the ledger, for stacked waves the last one's, has a `Checked:` line
     with the commit `<branch>` is at now, the full check hasn't run on this
     code. Read `full-check.md`, in this file's folder, and follow it. Stop and
     show the owner each failure the work made, and each it can't settle that no
     `Ruling:` line names.
   - On a conflict you can't resolve with certainty, run `cd "<worktree>" && git rebase --abort` and
     ask the owner.

3. Go on from your session's own folder. It was never in the worktree, unless it
   started there. Such a session stays in the worktree.

4. Check that this, run in `<main checkout>`, prints the base branch. If it
   doesn't, ask the owner.

   ```bash
   git -C "<main checkout>" branch --show-current
   ```

5. Merge, in `<main checkout>`:

   ```bash
   git -C "<main checkout>" merge --ff-only --no-overwrite-ignore "<branch>"
   ```

6. Only when the merge worked, and the ledger says this build made the worktree,
   remove it and then its branch, in `<main checkout>`. If you're still in the
   worktree, leave both, and give the owner these commands instead. For stacked
   waves, run the last one for each wave's branch:

   ```bash
   git -C "<main checkout>" -c status.showUntrackedFiles=normal worktree remove "<worktree>"
   git -C "<main checkout>" branch -d "<branch>"
   ```

**When git refuses**

- The merge isn't a fast-forward: the base branch moved again. Your session needn't
  move, since the commands go to the worktree by themselves. Start again from step 2.
- Anything else: show the owner what would be lost, and ask. Never use
  `git worktree remove --force` or `git branch -D`. Leave changes in the main
  checkout as they are.

## Keep

Say where the branch and the worktree are.

## A pull request

Only when the owner asks for one. Push the branch, open the pull request, and leave
the worktree in place.

## The next wave

Once the owner approves its outline, change the status to `Status: approved <date>`,
and commit only that. Then build it with the `build` skill. After a
merge, it starts from the base branch. Otherwise, it is stacked on this one.
