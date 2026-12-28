# Build coordination: <project>

Several sessions, called streams, build `<spec path>` at the same time. This file
speaks for the owner, and never records a shortcut as the owner's decision unless
the owner made it. Where it differs from a skill or steps file, follow this file.

## Owner decisions

- <date>: the plan is approved, with every wave's cut and its seam outlines. So is
  each stream's merge into `main`, made as the rules below say, and the
  coordinator's approval of each outline that passes review and stays in its
  stream's scope. Pushing isn't.
- <date>: the owner sees <a wave or stream> first. Until then, <what waits>.

## Streams

Wave <n> starts from `main` at `<commit>`.

| Stream | Session id | Outline | Status |
|---|---|---|---|
| coordinator: <title> | `<session id>` | | |
| <stream> | `<session id>` | `<outline path>` | <waiting, outlining, building, finished or archived> |

## Shared on this computer

| What | Use |
|---|---|
| <what can be copied> | Your own copy: `<name>-wave-<n>-<stream>` |
| <what can't be copied> | The lock `~/.local/state/emce-toolbox/<name>.lock` |

## Rulings that reach more than one stream

- <date>: <decision> — <why>

## Rules for every stream

**Start.** Every stream, the spare too, first runs
`git switch -c "wave-<n>-<stream>"`, since ending it deletes the branch it was given. If your start message says to wait, end your turn. A message wakes you.
Then take what is new on `main`, with the first command, or with the second if you
already have commits:

```bash
cd "<worktree>" && git merge --ff-only main
cd "<worktree>" && git rebase main
```

**Messages.** To message the coordinator, use `send_message`, to the session id
in the first row of Streams. Work on something else while you wait. With
nothing else left, end your turn.

**Your outline.** A seam stream builds from its approved outline once woken. Any
other stream writes its outline first:

1. Read every part of the spec. Then write the outline from your entry in the
   cut, by both contracts, in the outline's file, starting with the lines the
   streams contract gives. If it can't keep to the
   streams contract on size or shared units, ask the coordinator before its review.
2. Just before its review, commit it and take what is new on `main`, as above, so
   that the review sees every outline approved so far. Run the outside reviews on
   it, with the prompt from `cd "<worktree>" && review-prep spec --doc "<outline>"`, and handle the
   findings as for a spec.
3. Ask the coordinator for approval. List what a spec's handover lists about its
   findings, and confirm that the outline stays in your scope. On approval, set its
   status line by the streams contract, commit, and merge at once, as below, while
   your branch holds nothing but the outline. There is no branch review and no
   report, since no code moves.
4. End your turn. When the coordinator wakes you, take what is new on `main` by the
   Start commands, then build, taking the outline as your spec.

When the coordinator changes what your outline relies on, such as an interface or
the work you're given:

- Before you build, revise the outline, have it reviewed again, get approval, and
  merge it again.
- While you build, take the change by the rebase rule below, between groups. Where
  it touches a group you haven't built, revise that part of the outline on your
  branch, have it reviewed again, and get approval before that group builds. It
  reaches `main` with your branch, never early.

**Build** with the `build` skill, except here:

| The skill | You |
|---|---|
| Makes a worktree | Already have one |
| Reads the outline, the main file and the files the outline relies on | Read your entry in the wave's cut too, in the part that `## Parallel streams` names. Your builders don't read it |
| Starts the ledger | Write `Base: main`, and add this line, so that you see it after a compaction: `Rules: run git show main:docs/build/coordination.md and follow it` |
| Runs the full check at Finish | Skip it: it runs on `main` once every stream has merged |
| Stops, or asks the owner | Message the coordinator |
| Drops from the spec what earlier waves used, and writes the next wave's outline | Skip that |
| Writes the closing report | Settle every `Open:` line first, as **Merge** says. Write it to `docs/build/reports/<date>-<stream>.md`, and end it with what other streams must know |
| Adds the `Finished:` line, then lands | Merge as below, without asking. Add the line after your last merge |

**Questions**

- Decide what stays inside your own files, and record a ruling.
- Message the coordinator about anything that reaches another stream's files, a
  shared interface or the spec. First run
  `git show main:docs/build/coordination.md` again: your branch's copy is old.

**Files**

- Touch only what your entry in the cut gives you, your outline and your report.
  Add to a shared file as the cut says.
- The coordinator owns the spec and the rest of `docs/build/`. Your builders and
  reviewers read your branch's copy of the spec. So when the coordinator changes it,
  and again before the branch review, commit your work and run `cd "<worktree>" && git rebase main`.
  Do that only between groups: no builder or reviewer running, and every committed
  group with its `done` lines. A rebase changes commit hashes, so no group may be
  open across one. Leave the ledger's closed lines with the commit ids they have:
  find those commits in `git log` by their subjects.
- Never push. Never switch the main checkout's branch or leave changes in it.

**Tests.** Use your own copy of what can be copied, and take the lock for the rest.
Your builders and your reviewers don't see this file, so put both in their prompts,
with the lines below.

Run a command that needs a lock under it, with `run_command`, in the background and outside the sandbox. It waits its turn,
which isn't a hang: watch it once `lockf` or `flock` runs its command, as a child
process.
Commands that need the lock together run as one, such as `sh -c '<commands>'`.

| macOS | Linux |
|---|---|
| `cd "<worktree>" && lockf -k <lock> <command>` | `cd "<worktree>" && flock -o <lock> <command>` |

**Merge,** after the branch review. First, before the report too, take to the
coordinator each `Open:` ledger line it hasn't decided, and wait. Record its decision
as a `Ruling:` line that names the finding and says the coordinator decided. Your own
ruling doesn't count. If it wants a fix, build and review that as a follow-up before
you merge.

1. Commit your report. Then this must print nothing:

   ```bash
   cd "<worktree>" && git status --short --untracked-files=normal
   ```

2. Take in what is new. On a conflict you can't resolve with certainty, run
   `cd "<worktree>" && git rebase --abort` and message the coordinator.

   ```bash
   cd "<worktree>" && git rebase main
   ```

   If it took in changes outside `docs/build/`, run the tests for your changes
   again.

3. Compare the files you changed with what you may touch. Ask the coordinator about
   any other.

   ```bash
   cd "<worktree>" && git diff --name-only --no-renames main...HEAD
   ```

4. You have nothing to leave: merge from the worktree, with these.
5. Check that this, run in `<main checkout>`, prints `main`:

   ```bash
   git -C "<main checkout>" branch --show-current
   ```

   Only then merge there:

   ```bash
   git -C "<main checkout>" merge --ff-only --no-overwrite-ignore "<branch>"
   ```

   If it isn't a fast-forward, `main` moved: start again from step 2. If git refuses
   for another reason, leave the main checkout as it is and message the coordinator.
6. Message the coordinator with the commit, the report's path, what others must
   know, and the command that stops and deletes each of your own copies of what is
   shared. Run none of those: the owner runs them all at the pause.

**A shared interface that others wait for** is merged early, without a report. It
gets its own branch review first. Name its groups in that review, and the other
groups in the last one:

```bash
cd "<worktree>" && review-prep branch --ledger "<ledger>" --part "<groups>"
```

**When the coordinator asks for a follow-up,** there is no branch review and no
report. Give it to a builder. Its prompt, and the command's `<spec>` below, is
your outline when you have one, as for a fix to an `Open:` line, and otherwise
the spec's main file, with the parts the coordinator's message names. Have it
reviewed by one
`reviewer` agent, with
`Read <prompt> and follow it. Write your report to <folder>/own-1.md.`, where
`<prompt>` is the path this command prints, and `<folder>` its folder.
Pass no model or effort. Handle its findings as for a group.

```bash
cd "<worktree>" && review-prep branch --base <commit before the follow-up> --spec "<spec>" --part "<the follow-up>"
```

Merge as above, and put what the owner must know in your message.
