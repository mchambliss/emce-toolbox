# Outside reviews

Two reviewers each review a spec, a wave's outline or a finished branch. The
outside reviewer is Claude, and your own reviewer is Gemini. You check what they
find. Run every command from the working tree under review.

## A review the owner asks for by itself

Run the reviewers they name, or both, as "The first round" says, with these
changes:

- Commit nothing before it runs. The reviewers see the working tree as it stands.
- For code, write the prompt with one of these rows, not the table below. Add
  `--spec "<spec>"` if it has a spec. For a spec, use the table's spec rows.

  | Scope | Command |
  |---|---|
  | The whole project | `cd "<worktree>" && review-prep tree` |
  | Only its uncommitted changes | `cd "<worktree>" && review-prep tree --base HEAD` |
  | The change from a branch it started from | `cd "<worktree>" && review-prep tree --base <branch it started from>` |

- There is no ledger or handover: tell the owner the findings you checked, the
  ones you declined and why, and any failure.
- Fix nothing unless they ask. When they do, commit each fix by itself, by path,
  as `findings.md` says. A fix in a file that also holds uncommitted changes
  that aren't part of the fix stays uncommitted: tell the owner.

## The first round

1. When the owner has turned the outside reviewer off, your own reviewer reviews
   alone: skip this check and the outside reviewer. In a build, record that in a
   `Ruling:` line that says it is the owner's decision. Otherwise check that the
   outside reviewer may run. On a `fail` line, your own reviewer reviews alone:

   ```bash
   cd "<worktree>" && review-check claude
   ```

2. Commit your work, then write the prompt. A review of a spec being written or of
   a build's branch always commits first:

   | Review | Command |
   |---|---|
   | A spec | `cd "<worktree>" && review-prep spec --doc "<spec>"` |
   | A wave's outline | `cd "<worktree>" && review-prep spec --doc "<outline>"` |
   | A branch | `cd "<worktree>" && review-prep branch --ledger "<ledger>"` |

   It prints `prompt=<path>`. `<folder>` below is that file's folder. On a `fail`
   line, fix what it names and run it again.

3. Start both reviewers in one message:

   - The outside reviewer, with `run_command`, in the background and outside the sandbox:

     ```bash
     cd "<worktree>" && claude-review --prompt "<prompt>" --out "<folder>/outside-1.md"
     ```

   - Your own reviewer: the `reviewer` agent, with the prompt
     `Read <prompt> and follow it. Write your report to <folder>/own-1.md.`
     Pass no model or effort.

4. Wait for both. You're told when each finishes. Until then, change nothing in
   the working tree. The outside reviewer's review is in `outside-1.md`, and its
   command prints `ok conversation=<conversation>`. Your own reviewer's review is
   in `own-1.md`, or in its reply when it couldn't write that file.

5. In a build, add a `Review` line to the ledger, with its entries as
   `outside <conversation>, own <agent id>`.

## What to do with the findings

Read `findings.md`, in this file's folder, and follow it.

## A later round

1. Write `<folder>/review-<round>.md`. Don't run `review-prep`. It holds:
   - for a branch, the commits now under review, `<base>..<tip>`. `<base>` is what
     `cd "<worktree>" && git merge-base <base branch> HEAD` prints. For a tree review,
     the scope as the first prompt gave it. For a spec, its path;
   - each finding so far, and what was done about it;
   - a request to confirm the fixes, and to report only new `critical` or
     `must-fix` problems.
2. Resume the outside reviewer, in the background again:

   ```bash
   cd "<worktree>" && claude-review --prompt "<folder>/review-<round>.md" --out "<folder>/outside-<round>.md" --resume <conversation>
   ```

3. Resume your own reviewer with `send_message` to the agent's id:
   `Read <folder>/review-<round>.md and follow it. Write your report to <folder>/own-<round>.md.`
   If that agent is gone, make a new prompt with the command that made the first,
   and start a fresh one with a single message: `Read <prompt> and follow it.`,
   then the line above, which alone names the report. Pass no model or effort.
   For a `tree --base` review, that command takes `--base` with the start commit
   the first prompt names on its Scope line, so fixes committed since stay in
   scope.

4. Wait for whichever reviewers ran. Until then, change nothing in the working
   tree. Your own reviewer's review is in `own-<round>.md`, or in its reply. In a
   build, add the new `Review <round>:` line to the ledger once they finish.

## When a reviewer fails

A `fail` line from `review-check` or `claude-review` means the outside reviewer
failed. So does a review that says it couldn't read the work.

- One failed: the other's review stands. Don't stop.
- The handover or closing report quotes each failure. When both failed, it says
  that the work had no outside review.
