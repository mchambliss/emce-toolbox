---
name: build
description: Use to build an approved spec, or to resume a build that has a progress ledger.
---

# Build an approved spec

`<name>` is the spec's file name without `.md`. A spec in waves is built one wave
at a time: the build takes its current wave's outline,
`docs/build/outlines/<spec name>-wave-<n>.md` with the highest `<n>`, as its
spec, and is named for that file. A stream's build takes its own outline. The outline's `Spec:` line names the
spec's main file.

## Start

Read `../../contracts/ledger.md`. It gives the ledger's path and
lines.

1. Run `<plugin>/bin/build-status`. If it shows this build, you're resuming it:
   - work in `<worktree>`, the folder it names, but stay in your session's own: name
     files in the worktree by their full paths, and run each command with `workdir`
     set to it, unless its step says to run it in `<main checkout>`;
   - read the spec, as step 2 says;
   - trust the ledger and `git log` over your memory;
   - if a builder is still running, wait for its report;
   - a group with a `Group` line and no `done` or `set aside` lines is open. Once
     its builder has reported, review it, as in Build;
   - uncommitted changes are unfinished work. Look at them and carry on from them;
   - go on at the first task with no `done` or `set aside` line. With none left, go
     on at Finish.
2. Read the spec, which for a spec in waves is its current wave's outline. Its
   status must be `approved` or `dive in`. Otherwise stop, and ask the owner
   whether it is approved. For an outline, read too the main file on its `Spec:`
   line and each file on its `Relies on:` list, and no other part of the spec.
3. If this wave is stacked on the one before it, stay in that wave's worktree, and
   make this wave's branch there with this step's last command. The ledger's `Base:`
   is the earlier wave's branch, and its `Worktree:` is what the earlier ledger says.
   Go on at step 5.

   Otherwise, if the session is already in a worktree, find the branch the worktree
   started from. This lists the local branches at its commit:

   ```bash
   git for-each-ref --points-at HEAD --format='%(refname:short)' refs/heads/
   ```

   On a branch, the list holds the worktree's own branch too. Leave that one out.
   With exactly one other, that branch is the ledger's `Base:`. With none or
   several, ask the owner which branch the worktree started from. The ledger's
   `Worktree:` is `already here`. Then:
   - on a branch, the build stays on it;
   - with no branch, make the build's branch there:

   ```bash
   git switch -c "<name>"
   ```

4. Make a worktree, unless the session is already in one. It gets only what is
   committed, so commit the spec's uncommitted files and no others: for an outline,
   the outline, the main file and its folder of parts.
   Then, from the repository's top folder:

   ```bash
   git check-ignore ".worktrees/<name>"
   ```

   If that prints nothing, git doesn't ignore the folder yet:

   ```bash
   mkdir -p .worktrees && printf '\n*\n' >> .worktrees/.gitignore
   ```

   Then create it:

   ```bash
   git worktree add ".worktrees/<name>" -b "<name>" HEAD
   ```

   `<worktree>` is the new worktree's full path. Your session stays in its own
   folder: name every file in the worktree by its full path, and run each of the
   build's commands with `workdir` set to `<worktree>`, unless its step says to run
   it in `<main checkout>`.

   The new worktree has none of the ignored files, such as installed dependencies
   or local settings. Set it up as the project's docs say. If the main checkout has
   a `.worktreeinclude`, copy the ignored files it names.

5. At the top of the working tree, make the ledger's folder and have git ignore it.
   Then start the ledger.

   ```bash
   mkdir -p ".toolbox/<name>" && printf '*\n' > .toolbox/.gitignore
   ```

6. Run the project's full check, unless a passing run on this code is already in
   this conversation. Send its output to a log, and read only what failed:

   ```bash
   <full check> > ".toolbox/<name>/checks.log" 2>&1
   ```

   Give each command of a longer check its own redirect, with `>>` after the
   first.

   For each failure that was already there, add a `Ruling:` line that says so.

## Build

A group gets one `Group` line, holding what `git rev-parse HEAD` prints, written
when you start its first builder that commits, or before you commit its files
yourself. Later builders that fix its findings add none.

- Give each group, in order, to its own builder subagent (`<plugin>/agents/builder.md`). You write
  no code.
- **The kind of work:** judge it from what each task builds, never from a label
  in the spec or from the lack of a marked risk. Dispatch a group as routine work
  only when every task is plainly routine, and any other as judgment work, with
  the model and effort the Subagents rule gives each.
- **The prompt** holds the spec's path, the group, the rulings that touch it, and
  what earlier builders said it must know. For an outline, it holds the main
  file's path too. It repeats nothing the spec says.
  It names the worktree's full path as the working tree.
- **Groups run at the same time** only when their files don't overlap. Tell those
  builders not to commit. Commit each group's files by itself, by path, one group
  after another, and review each group once all of them are committed. Give
  their builders the fixes one at a time, and commit each yourself, by path,
  before the next. Add their `done` lines only after every one of their reviews
  is over.
- **After each report:**
  1. Look at the diff and the commits to confirm the report.
  2. Run `<plugin>/bin/review-prep group --ledger "<ledger>" --group <n>`. When later commits
     are already on the branch, add `--tip <commit>` with the group's last commit.
     It prints `prompt=<prompt>`, and `<folder>` is that file's folder.
  3. Start one reviewer subagent (`<plugin>/agents/reviewer.md`) with
     `Read <prompt> and follow it. Write your report to <folder>/own-1.md.`
     Pass the effort that the Subagents rule gives the reviewer. Its review is in that file, or in its reply when it
     couldn't write the file.
  4. Read `../../steps/findings.md`. Grade and fix the findings
     by its "Group or branch" column, and check the risks as it says. For the
     fixes and any later round:
     - resume the group's builder with `followup_task` when every fix is routine,
       or when it ran as judgment work. Otherwise give the fixes to a new
       builder, as judgment work;
     - when another round runs, resume the reviewer with `followup_task`. Name this
       group's fixes' commits, which are under review too, and each finding so far,
       with what was done about it. Ask it to confirm the fixes and report only new
       `must-fix` problems. End with `Write your report to <folder>/own-<round>.md.`
       If it is gone, start a fresh one, with `Read <prompt> and follow it.` before
       that message. Pass the effort that the Subagents rule gives the reviewer.
  5. Then add the `done` lines.

  A build with one group skips steps 2 to 4: the branch review covers the same
  commits.
- **Run the real thing early,** as soon as there is something to run.

## Don't wait for the owner

- **A question:** decide it by the standard, the sound way, even when that costs
  more, and add a `Ruling:` line. When the sound way needs files outside the
  group, the ruling widens the group. A tangle in code the work doesn't change is
  an `Idea:` line.
- **A spec that asks for a shortcut** it doesn't record as the owner's decision:
  rule for the sound way.
- **Extra work or a better approach:** add it only if what the spec builds would be
  broken without it. Otherwise add an `Idea:` line, and don't act on it.
- **A task that still fails after three attempts:** set it aside, as below.
- **Ledger lines:** add them with `apply_patch`.

Stop only for:

- a destructive or irreversible operation;
- a security-sensitive action;
- a side effect outside the worktree that needs asking first;
- a spec so broken that every path is a guess.

## Set a task aside

1. Let every other builder finish. Answer one that is `blocked` on a question, and
   let it go on. Commit all finished work, or the stash takes it too.
2. Stash what is left of the task:

   ```bash
   git stash push --include-untracked -m "set aside: Task <id>"
   ```

3. Find the stash's commit, on the line with this branch and task. There is none if
   there was nothing to stash. Every worktree shares this list, so never pop, drop
   or clear it.

   ```bash
   git stash list --format="%H %gs"
   ```

4. Revert the task's commits, if it has any, newest first:

   ```bash
   git revert --no-edit <commits>
   ```

   On a conflict, keep what later tasks need, `git add` the files, and run
   `git revert --continue --no-edit`.
5. Run the tests for the code the revert touched, and confirm that they pass.
6. Add the `set aside` line, with the stash's commit in its why. Do the same for
   every task that depends on this one.

## Finish

1. Read `../../steps/review.md` and have the branch reviewed.
2. When the review is over, with no round running or to come and its last fixes
   committed, run the full check once, as at Start. Fix every failure except one
   that a `Ruling:` line recorded at Start as already failing. A check that
   didn't exist at Start has no such line, so its failure gets fixed. Give the fix
   to a builder, as the kind of work it is. Have the fix reviewed by one
   reviewer subagent (`<plugin>/agents/reviewer.md`), with
   `Read <prompt> and follow it. Write your report to <folder>/own-1.md.`, where
   `<prompt>` is the path this command prints, and `<folder>` its folder.
   Pass the effort that the Subagents rule gives the reviewer. Handle its findings as in step 4 of "After each report".
   Then run the full check again.

   ```bash
   <plugin>/bin/review-prep branch --ledger "<ledger>" --base <commit before the fix> --part "a fix for what the full check found"
   ```

   This prompt replaces the branch review's, whose review is over by then.
3. If another wave follows, read `../../contracts/spec.md`, then
   the spec's main file and every part. On this branch, drop from the spec what
   only the waves before this one used, and write the next wave's outline in
   `docs/build/outlines/`, as the contract says. Commit them, and have the outline
   reviewed. Then change its status line as the contract says, and commit that.
4. Write the report that `../../steps/closing-report.md` describes.
5. If another wave follows and its outline is no longer a draft, go on without the
   owner. Save the report as `report.md`, beside the ledger, and build that wave from
   Start, stacked on this one. Add this ledger's `Finished:` line only once the new
   wave's ledger is there, so that another session always finds the build. The steps
   below wait for the last wave, or for an outline that stays a draft.
6. Add the `Finished:` line.
7. Read `../../steps/landing.md`. Send the report and its question
   as one message.
