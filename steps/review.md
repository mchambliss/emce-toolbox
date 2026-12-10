# Outside reviews

Gemini and Claude each review a spec, a wave's outline or a finished branch. You
check what they find. Run every command from the working tree under review.

## The first round

1. Check that Gemini may run. On a `fail` line, Claude reviews alone:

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

   - Gemini, with the Bash tool's `run_in_background`:

     ```bash
     agy-review --prompt "<prompt>" --out "<folder>/gemini-1.md"
     ```

   - Claude: the `emce-toolbox:reviewer` agent, with the prompt
     `Read <prompt> and follow it.` Pass no model or effort.

4. Wait for both. You're told when each finishes. Until then, change nothing in
   the working tree. Gemini's review is in `gemini-1.md`, and its command prints
   `ok conversation=<conversation>`. Claude's review is the agent's report.

5. In a build, add a `Review` line to the ledger. For a reviewer that failed, write
   its failure in place of its id.

## What to do with the findings

Check each finding against the spec or the code. Grade it yourself, whatever its
reviewer called it. Decline a wrong one, or an unlikely case with little cost, with
a reason. Count one that both raised once.

| | Spec or outline | Group or branch |
|---|---|---|
| Grades | `critical`: it would have built the wrong thing, or it plans a break of the standard that the spec doesn't record as the owner's decision. Otherwise `minor` | `must-fix`: it blocks a merge, as does every break of the standard. Otherwise `should-fix` |
| Fix | Every `critical`, and each `minor` worth taking | Every `must-fix`, and each `should-fix` that someone using the software would meet |
| Not fixed | The handover lists it, with why | A `Ruling:` line |
| Asks for more than the spec, or another approach | The handover lists it, with your view | An `Idea:` line. Work the standard needs is part of the spec. Neither a ruling nor the spec excuses a break of the standard, unless the spec records the owner's decision to allow it. |
| Another round | Only after a real `critical`. Two rounds at most | Only after you fix a `must-fix`. Three rounds at most |
| Who reviews again | Both | Whoever raised a `must-fix` you fixed |
| Still open after the last round | The handover lists it, with your position | An `Open:` line |

- Fix everything in one pass, from the complete list:
  - On a spec, or outside a build: do it yourself.
  - For a group: resume the group's builder when every fix is routine, as the
    build skill defines it, or when the builder ran on Opus. Otherwise give the
    fixes to a new builder, passing neither model nor effort. When another round
    runs, resume the reviewer with `SendMessage`, naming the fixes' commits. If
    that reviewer is gone, start a fresh one on the group's whole range, with a
    new prompt from `review-prep group`.
  - For a branch: give the list to one builder, with `model: sonnet` and
    `effort: medium` only when every fix is routine, and otherwise neither.
- Then run the tests for the fixes, and commit. Outside a build, run the
  project's full check.
- Check each risk a group or branch review names. One that proves real is a
  finding. Drop one that the build's own checks settle. The rest go in the
  closing report.

## A later round

This is for a spec or a branch. A group's later round is its resumed reviewer.

1. Write `<folder>/review-<round>.md`. Don't run `review-prep`. It holds:
   - for a branch, the commits now under review, `<base>..<tip>`. `<base>` is what
     `git merge-base <base branch> HEAD` prints. For a spec, its path;
   - each finding so far, and what was done about it;
   - a request to confirm the fixes, and to report only new `critical` or
     `must-fix` problems.
2. Resume Gemini, in the background again:

   ```bash
   agy-review --prompt "<folder>/review-<round>.md" --out "<folder>/gemini-<round>.md" --resume <conversation>
   ```

3. Resume Claude with `SendMessage` to the agent's id:
   `Read <folder>/review-<round>.md and follow it.` If that agent is gone, start a
   fresh one on the whole range, with a new prompt from `review-prep`.

4. Wait for whichever reviewers ran. Until then, change nothing in the working
   tree. In a build, add the new `Review <round>:` line to the ledger once they
   finish.

## When a reviewer fails

A `fail` line from `review-check` or `agy-review` means Gemini failed. So does a
review that says it couldn't read the work.

- One failed: the other's review stands. Don't stop.
- The handover or closing report quotes each failure. When both failed, it says
  that the work had no outside review.

## A review the owner asks for by itself

Run the reviewers they name, or both. There is no ledger or handover: tell them
the findings you checked, the ones you declined and why, and any failure. Fix
them only if they asked for that.
