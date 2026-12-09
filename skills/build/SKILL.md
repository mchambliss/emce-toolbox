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
Task <group>.<task>: done (<commits>)
Task <group>.<task>: set aside — <why> — <cost if wrong>
Ruling: <decision> — <why> — <cost if wrong>
Idea: <idea> (from <source>) — <your view>
Open: <review finding> — <your position> — <cost if wrong>
Review <round>: gemini <conversation>, claude <agent id>
Finished: <full commit>
```

## Build

The outline gives the size.

- **Small:** build the tasks yourself, in order, running each one's tests. Commit
  each one.
- **Medium, or a wave of that size:** give each group, in order, to its own
  `emce-toolbox:builder` agent. Pass `model: sonnet` and `effort: medium` for a
  group with no marked risk and nothing the spec leaves to the builder. Otherwise
  pass neither.
- **The prompt** holds the spec's path, the group, the rulings that touch it, and
  what earlier builders said it must know. It repeats nothing the spec says.
- **Groups run at the same time** only when their files don't overlap. Tell those
  builders not to commit. Commit each group's files yourself, by path.
- **After each report,** look at the diff and the commits. Where it repeats code
  from an earlier group, or the same pattern twice, the next builder first moves
  it into one shared piece. With no next builder, resume this one. Then add the
  ledger lines.
- **A task with a marked risk** is reviewed before its `done` line, by one
  `emce-toolbox:reviewer` agent. Its prompt holds the task, the risk, the commits,
  and the grades: `must-fix` blocks a merge, the rest is `should-fix`, and an
  unlikely case with little cost isn't a finding. Have whoever built it fix each
  `must-fix`, and each `should-fix` that someone using the software would meet or
  that is copied logic, a broken architecture rule or a weak check, by resuming
  that builder. Then resume the reviewer to check the fix.
- **Run the real thing early,** as soon as there is something to run.

## Don't wait for the owner

- **A question:** decide it, and add a `Ruling:` line.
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
   committed, run the full check once, as at Start. If anything that passed at Start fails, fix it and run the full check
   again. Have a fix that touches a marked risk reviewed, as in Build.
3. If another wave follows, write its outline into the spec on this branch, in the
   form the `emce-toolbox:brainstorm` skill gives. Commit it and have it reviewed.
4. Write the report that `${CLAUDE_PLUGIN_ROOT}/steps/closing-report.md` describes.
5. Add the `Finished:` line.
6. Read `${CLAUDE_PLUGIN_ROOT}/steps/landing.md`. Send the report and its question
   as one message.
