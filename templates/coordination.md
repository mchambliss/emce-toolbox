# Build coordination: <project>

Several sessions, called streams, build `<spec path>` at the same time. This file
speaks for the owner, and never records a shortcut as the owner's decision unless
the owner made it. Where it differs from a skill or steps file, follow this file.

## Owner decisions

- <date>: wave <n> and its streams are approved. So is each stream's merge into
  `main`, made as the rules below say. Pushing isn't.

## Streams

| Stream | Session id | Groups | Owns | May add to | Waits for | Status |
|---|---|---|---|---|---|---|
| coordinator: <title> | `<session id>` | | The spec, and `docs/build/` except the reports | | | |
| <stream> | `<session id>` | <groups> | <paths> | <shared files> | <stream and what it merges> | <waiting, working, merged or archived> |

## Shared files

| File | How to add to it |
|---|---|
| <file> | <such as one entry per line, in sorted order> |

## Shared on this computer

| What | Use |
|---|---|
| <what can be copied> | Your own copy: `<name>-<stream>` |
| <what can't be copied> | The lock `~/.local/state/emce-toolbox/<name>.lock` |

## Rulings that reach more than one stream

- <date>: <decision> — <why>

## Rules for every stream

**Start.** If your start message says to wait, read this file and the outline, then
end your turn. A message wakes you. Then take what is new on `main`, with the first
command, or with the second if you already have commits:

```bash
git merge --ff-only main
git rebase main
```

**Build** with the `emce-toolbox:build` skill, except here:

| The skill | You |
|---|---|
| Makes a worktree | Already have one |
| Starts the ledger | Write `Base: main`, and add this line, so that you see it after a compaction: `Rules: run git show main:docs/build/coordination.md and follow it` |
| Stops, or asks the owner | Message the coordinator |
| Widens a group, or rules against a shortcut in the spec | Only inside what you own. A fix that needs other files, such as extracting code another stream owns, or a ruling against the spec, goes to the coordinator first |
| Starts a reviewer | Add your own copies and locks to its prompt |
| Writes the next wave's outline | Skip that |
| Writes the closing report | Write it to `docs/build/reports/<date>-<stream>.md`, and end it with what other streams must know |
| Adds the `Finished:` line, then lands | Merge as below, without asking. Add the line after your last merge |

**Questions**

- Decide what stays inside your own files, and record a ruling.
- Message the coordinator about anything that reaches another stream's files, a
  shared interface or the spec. First run
  `git show main:docs/build/coordination.md` again: your branch's copy is old. Then
  use `SendMessage`, to the session id in the first row of Streams.
- Work on something else while you wait. With nothing else left, end your turn.

**Files**

- Touch only what you own, what you may add to, and your report.
- Only the coordinator edits the spec and this file. Your builders and reviewers
  read your branch's copy of the spec. So when the coordinator changes it, and again
  before the branch review, commit your work and run `git rebase main`. Do that only
  between groups: no builder or reviewer running, and every committed group with
  its `done` lines. A rebase changes commit hashes, so no group may be open across
  one.
- Never push. Never switch the main checkout's branch or leave changes in it.

**Tests.** Use your own copy of what can be copied, and take the lock for the rest.
Your builders and your reviewers don't see this file, so put both in their prompts.

Take a lock with the Bash tool's `run_in_background`:

| To | macOS | Linux |
|---|---|---|
| Run one command. It waits its turn | `lockf -k <lock> <command>` | `flock -o <lock> <command>` |
| Hold it across several. It prints `held`, or exits at once if the lock is taken | `lockf -k -t 0 <lock> sh -c 'echo held; sleep 1800'` | `flock -n -o <lock> sh -c 'echo held; sleep 1800'` |

A held lock is yours for 30 minutes. Stop the command as soon as you're done.

**Merge,** after the branch review:

1. Commit your report. Then this must print nothing:

   ```bash
   git status --short --untracked-files=normal
   ```

2. Take in what is new. On a conflict you can't resolve with certainty, run
   `git rebase --abort` and message the coordinator.

   ```bash
   git rebase main
   ```

   If it took in new commits, run the tests for your changes again. The full check
   runs on `main` once every stream has merged.

3. Compare the files you changed with what you may touch. Ask the coordinator about
   any other.

   ```bash
   git diff --name-only --no-renames main...HEAD
   ```

4. Call `ExitWorktree` with `keep`. It does nothing in a session that didn't come in
   with `EnterWorktree`. If it took you out, go back with `EnterWorktree` before any
   more work on the branch, such as when `main` moved.
5. Check that this prints `main`:

   ```bash
   git -C "<main checkout>" branch --show-current
   ```

   Only then merge:

   ```bash
   git -C "<main checkout>" merge --ff-only --no-overwrite-ignore "<branch>"
   ```

   If it isn't a fast-forward, `main` moved: start again from step 2. If git refuses
   for another reason, leave the main checkout as it is and message the coordinator.
6. After your last merge, delete your own copies of what is shared.
7. Message the coordinator with the commit, the report's path and what others must
   know.

**A shared interface that others wait for** is merged early, without a report. It
gets its own branch review first. Name its groups in that review, and the other
groups in the last one:

```bash
review-prep branch --ledger "<ledger>" --part "<groups>"
```

**When the coordinator asks for a follow-up or the next wave's outline,** there is
no branch review and no report. For the outline, you may edit the spec, and you have
it reviewed as a spec. Give a follow-up to a builder, and have it reviewed by one
`emce-toolbox:reviewer` agent, with the prompt from this command. Handle its findings
as for a group.

```bash
review-prep branch --base <commit before the follow-up> --spec "<spec>" --part "<the follow-up>"
```

Merge as above, and put what the owner must know in your message.
