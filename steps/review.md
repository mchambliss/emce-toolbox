# Outside reviews

Two reviewers each review a spec, a wave's outline or a finished branch. The
outside reviewer is Gemini, and your own reviewer is Claude. You check what they
find. Run every command from the working tree under review.

## The first round

1. Check that the outside reviewer may run. On a `fail` line, your own reviewer
   reviews alone:

   ```bash
   review-check agy
   ```

2. Commit your work, then write the prompt:

   | Review | Command |
   |---|---|
   | A spec | `review-prep spec --doc "<spec>"` |
   | Wave `<n>`'s outline | `review-prep spec --doc "<spec>" --wave <n>` |
   | A branch | `review-prep branch --ledger "<ledger>"` |
   | A branch with no ledger | `review-prep branch --base <branch it started from>`, and `--spec "<spec>"` if it has one |

   It prints `prompt=<path>`. `<folder>` below is that file's folder. On a `fail`
   line, fix what it names and run it again.

3. Start both reviewers in one message:

   - The outside reviewer, with the Bash tool's `run_in_background`:

     ```bash
     agy-review --prompt "<prompt>" --out "<folder>/outside-1.md"
     ```

   - Your own reviewer: the `emce-toolbox:reviewer` agent, with the prompt
     `Read <prompt> and follow it.` Pass no model or effort.

4. Wait for both. You're told when each finishes. Until then, change nothing in
   the working tree. The outside reviewer's review is in `outside-1.md`, and its
   command prints `ok conversation=<conversation>`. Your own reviewer's review is
   the agent's report.

5. In a build, add a `Review` line to the ledger, with its entries as
   `outside <conversation>, own <agent id>`.

## What to do with the findings

Read `findings.md`, in this file's folder, and follow it.

## A later round

1. Write `<folder>/review-<round>.md`. Don't run `review-prep`. It holds:
   - for a branch, the commits now under review, `<base>..<tip>`. `<base>` is what
     `git merge-base <base branch> HEAD` prints. For a spec, its path;
   - each finding so far, and what was done about it;
   - a request to confirm the fixes, and to report only new `critical` or
     `must-fix` problems.
2. Resume the outside reviewer, in the background again:

   ```bash
   agy-review --prompt "<folder>/review-<round>.md" --out "<folder>/outside-<round>.md" --resume <conversation>
   ```

3. Resume your own reviewer with `SendMessage` to the agent's id:
   `Read <folder>/review-<round>.md and follow it.` If that agent is gone, start a
   fresh one with a new prompt from the command that made the first.

4. Wait for whichever reviewers ran. Until then, change nothing in the working
   tree. In a build, add the new `Review <round>:` line to the ledger once they
   finish.

## When a reviewer fails

A `fail` line from `review-check` or `agy-review` means the outside reviewer
failed. So does a review that says it couldn't read the work.

- One failed: the other's review stands. Don't stop.
- The handover or closing report quotes each failure. When both failed, it says
  that the work had no outside review.

## A review the owner asks for by itself

Run the reviewers they name, or both. There is no ledger or handover: tell them
the findings you checked, the ones you declined and why, and any failure. Fix
them only if they asked for that.
