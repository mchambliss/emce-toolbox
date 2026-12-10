---
name: build
description: Use to build an approved spec, or to resume a build that has a progress ledger.
---

# Build an approved spec

`<name>` is the spec's file name without `.md`, plus `-wave-<n>` when you build a
wave.

## Start

1. Run `build-status`. If it shows this build, you're resuming it:
   - call `EnterWorktree` with its working tree, unless you're already there;
   - trust the ledger and `git log` over your memory;
   - if a builder is still running, wait for its report;
   - a group with a `Group` line and no `done` or `set aside` lines is open. Once
     its builder has reported, review it, as in Build;
   - uncommitted changes are unfinished work. Look at them and carry on from them;
   - go on at the first task with no `done` or `set aside` line. With none left, go
     on at Finish.
2. Read the spec. Its status must be `approved` or `dive in`. For a wave, that is
   the status of the wave's outline. Otherwise stop, and ask the owner whether it
   is approved.
3. Make a worktree, unless the session is already in one. It gets only what is
   committed, so if the spec has uncommitted changes, commit that file and no other.
   Then, from the repository's top folder:

   ```bash
   git check-ignore ".claude/worktrees/<name>"
   ```

   If that prints nothing, git doesn't ignore the folder yet:

   ```bash
   printf '\n.claude/worktrees/\n' >> "$(git rev-parse --git-path info/exclude)"
   ```

   Then create it:

   ```bash
   git worktree add ".claude/worktrees/<name>" -b "<name>" HEAD
   ```

   Call `EnterWorktree` with its path. Don't let that tool create the worktree: it
   can start from the remote's branch, without your local commits.

   The new worktree has none of the ignored files, such as installed dependencies
   or local settings. Set it up as the project's docs say. If the main checkout has
   a `.worktreeinclude`, copy the ignored files it names.

4. At the top of the working tree, make the ledger's folder and have git ignore it.
   Then start the ledger.

   ```bash
   mkdir -p ".toolbox/<name>" && printf '*\n' > .toolbox/.gitignore
   ```

5. Run the project's full check, unless a passing run on this code is already in
   this conversation. Send its output to a log, and read only what failed:

   ```bash
   <full check> > ".toolbox/<name>/checks.log" 2>&1
   ```

   Give each command of a longer check its own redirect, with `>>` after the
   first.

   For each failure that was already there, add a `Ruling:` line that says so.

## The ledger

`.toolbox/<name>/progress.md`, in the working tree. It is what survives a
compaction, so add each line as soon as it is true.

```text
# Ledger: <spec path>
Part: <the groups this build covers>
Base: <the branch this one started from>
Worktree: <made by this build | already here>
Group <group>: from <commit>
Task <group>.<task>: done (<commits>)
Task <group>.<task>: set aside — <why> — <cost if wrong>
Ruling: <decision> — <why> — <cost if wrong>
Idea: <idea> (from <source>) — <your view>
Open: <review finding> — <your position> — <cost if wrong>
Review <round>: gemini <conversation>, claude <agent id>
Finished: <full commit>
```

## Build

A group gets one `Group` line, holding what `git rev-parse HEAD` prints, written
when you start its first builder that commits, or before you commit its files
yourself. Later builders that fix its findings add none.

- Give each group, in order, to its own `emce-toolbox:builder` agent. You write
  no code.
- **The model:** pass `model: sonnet` and `effort: medium` for a routine,
  well-specified group: existing patterns, styling, straightforward wiring,
  renames, configuration, docs and routine test additions. Pass neither for any
  other group, such as one with a marked risk, complex logic, concurrency or
  debugging, a refactor across many modules, or one that designs or builds an
  interface or a shared unit. Judge whether a group is routine from its tasks,
  not from a label in the spec. With neither, the builder runs on Opus at
  `high`. Never pass a stronger model or effort.
- **The prompt** holds the spec's path, the group, the rulings that touch it, and
  what earlier builders said it must know. It repeats nothing the spec says.
- **Groups run at the same time** only when their files don't overlap. Tell those
  builders not to commit. Commit each group's files by itself, by path, one group
  after another, and review each group once all of them are committed. Commit
  their fixes yourself too, by path. Add their `done` lines only after every one
  of their reviews is over.
- **After each report:**
  1. Look at the diff and the commits to confirm the report.
  2. Run `review-prep group --ledger "<ledger>" --group <n>`. When later commits
     are already on the branch, add `--tip <commit>` with the group's last commit.
  3. Start one `emce-toolbox:reviewer` agent with `Read <prompt> and follow it.`
     Pass no model or effort.
  4. Read `${CLAUDE_PLUGIN_ROOT}/steps/review.md`. Grade and fix the findings by
     the "Group or branch" column of its findings table, and check the risks as
     it says. For the fixes and any later round:
     - resume the group's builder with `SendMessage` when every fix is routine,
       or when it ran on Opus. Otherwise give the fixes to a new builder,
       passing neither model nor effort;
     - when another round runs, resume the reviewer with `SendMessage`, naming
       the fixes' commits. If it is gone, start a fresh one with a new prompt
       from the command that made the first.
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
- **A shell command:** keep it plain, with no variables, `$?`, or groups in braces
  or parentheses. Claude Code would ask before it runs some of those. Add ledger
  lines with the Edit tool.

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
   `git revert --continue`.
5. Run the tests for the code the revert touched, and confirm that they pass.
6. Add the `set aside` line, with the stash's commit in its why. Do the same for
   every task that depends on this one.

## Finish

1. Read `${CLAUDE_PLUGIN_ROOT}/steps/review.md` and have the branch reviewed.
2. When the review is over, with no round running or to come and its last fixes
   committed, run the full check once, as at Start. If anything that passed at
   Start fails, give the fix to a builder, with the model rule from Build. Have
   the fix reviewed by one `emce-toolbox:reviewer` agent, with the prompt from
   this command. Handle its findings as in step 4 of "After each report".
   Then run the full check again.

   ```bash
   review-prep branch --ledger "<ledger>" --base <commit before the fix> --part "a fix for what the full check found"
   ```

   This prompt replaces the branch review's, whose review is over by then.
3. If another wave follows, write its outline into the spec on this branch, in the
   form the `emce-toolbox:brainstorm` skill gives. Commit it and have it reviewed.
4. Write the report that `${CLAUDE_PLUGIN_ROOT}/steps/closing-report.md` describes.
5. Add the `Finished:` line.
6. Read `${CLAUDE_PLUGIN_ROOT}/steps/landing.md`. Send the report and its question
   as one message.
