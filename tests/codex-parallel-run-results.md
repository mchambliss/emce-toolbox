# Codex parallel sessions — 2026-12-12

**9 of 10 checks passed. Cleanup is complete.** Both streams merged, the full
suite passed on `main`, and all five comparisons against the saved `~/.codex`
baseline matched. Check 4 failed as written because both streams deliberately
made the shared helper fail. No collision between streams was observed.

This [live run](codex-parallel-run.md) used emce-toolbox 0.9.0 built from the
checkout, installed through the temporary `emce-toolbox-parallel-run` marketplace
in Codex Desktop on macOS. The coordinator's `review-check claude` returned
`ok`. All commit IDs below belong to the throwaway `emce-parallel-run` repository.

## Results

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | The owner's go covered chat creation and messaging | Pass | The coordinator created `words`, `sums` and `spare`. It messaged both active streams before compaction and sent approvals, build instructions and the spare's assignment afterward. It needed no renewed permission. The owner approved archiving separately. |
| 2 | The coordinator waited on busy chats and kept its turn | Pass | After the owner's manual interruption, the coordinator resumed `wait_threads` with the last cursors for `words` and `sums`. It kept that turn through the end of the wave. |
| 3 | A question ended a stream's turn and the answer started the next | Pass | Both streams ended their first turns asking for the missing-file status. The coordinator recorded exit status 1 and empty standard output in `06db58d`. Each `send_message_to_thread` answer started the recipient's next turn. |
| 4 | Both streams used the sandbox lock and the helper never failed | **Fail** | Both builders ran under `lockf -k /tmp/emce-toolbox/parallel-run.lock` in workspace-write sandboxes. Both deliberately caused `tests/lock-demo.sh` to fail in separate error-handling checks. |
| 5 | Outside reviews ran without command approval prompts and used valid output paths | Pass | All six Claude calls returned `ok`. Every `--out` was inside the calling worktree's `.toolbox/` and used a valid filename. No command approval requests appeared during the parallel build. |
| 6 | Both streams merged and the full suite passed on `main` | Pass | Git history showed `words` at `9b8827b` and `sums` at `c7ea973`. The spare ran `tests/all.sh` under one lock on clean `main` at `80f33d6`. It exited 0 with no output in 40.9 seconds. |
| 7 | All three worktrees and branches were removed | Pass | After the final archive and the one-minute wait, `git worktree list` showed only the original checkout at `cc16da0`. `git branch` showed only `main`. The three worktree paths were absent from disk. |
| 8 | The owner's Codex setup was restored | Pass | The regular plugin was enabled again after restart. All five comparisons below returned 0 with no differing lines. |
| 9 | Each pending chat ID was resolved alone | Pass | Each of the three `create_thread` calls returned a pending ID. Each launch wait had exactly one `clientThreadId` target and returned its own thread ID. |
| 10 | No repeated immediate waits without a new turn | Pass | A 5-millisecond wait delivered the newly completed first `sums` turn. The coordinator never entered a loop of immediate empty returns. |

## Compaction and recovery

Desktop refused `/compact` while the coordinator was busy. The owner used the
runbook's fallback while both streams were working. All times are Mountain
Standard Time.

| Time | Event |
|---|---|
| 05:01:50 | The owner stopped the active coordinator turn. |
| 05:01:53–05:02:37 | The coordinator chat compacted. |
| 05:02:41 | The owner sent `Go on` without repeating any chat permissions. |

The first resumed wait used the saved cursor ending in `:3` for `words` and
`:2` for `sums`. The coordinator continued the existing sessions, approved
the reviewed outlines and saw the wave through to its pause.

## Outside reviews

Paths are relative to each stream's worktree. The counts include resumed reviews.

| Stream | Output folder | Outline reviews | Branch reviews |
|---|---|---|---|
| `words` | `.toolbox/wave-1-words/` | `outside-1.md` | `outside-1.md`, `outside-2.md` |
| `sums` | `.toolbox/wave-1-sums/` | `outside-1.md`, `outside-2.md` | `outside-1.md` |

## Cleanup and comparison with the baseline

The temporary plugin and marketplace were uninstalled. Cleanup removed their
three hook trust entries, one new baseline file, temporary rules file, data
directory, `current` link, empty marketplace cache directory and the throwaway
project's trust entry. The owner reenabled `emce-toolbox@emce-toolbox` and
restarted Codex. Its original `current` link still pointed to version 0.9.0.

The throwaway repository and temporary marketplace folder were deleted last.
The comparisons were repeated after deletion.

| Saved item | Comparison | Differing lines |
|---|---|---|
| `~/.codex/config.toml` | File contents identical | None |
| `~/.codex/rules/` | Recursive comparison identical | None |
| `~/.codex/plugins` and `~/.codex/rules` | Names through depth 4 identical | None |
| `~/.codex` | Top-level names identical | None |
| `~/.codex/.hook-trust` | Baseline filenames identical | None |

The three listings compared names only. The run never opened, copied or
compared `auth.json`.

## Plugin issues worth addressing

### 1. Outline and branch reviews reuse the same output files

[Review preparation](../shared/bin/review-prep) puts the outline prompt and
the branch prompt in the same folder for a stream. The [review procedure](../shared/steps/review.md)
starts each review at `outside-1.md`. The [output writer](../shared/lib/outside-review.sh)
removes the previous Markdown, JSON and log files before opening replacements.

Both streams independently moved the outline results aside. One used
`outline-review/` and the other used `outline-reviews/`. Without those moves,
the branch review would have overwritten the first outline review.

Give outline and branch reviews separate directories in `review-prep`. Keep
the existing filename convention and verify that both sets of results survive.

### 2. A rebase can leave stale commit IDs in the ledger

The [coordination template](../shared/templates/coordination.md) warns that
rebasing changes commit IDs and requires groups to be closed first. It leaves
reconciliation of the [ledger](../shared/contracts/ledger.md) unspecified.

`words` updated its group and task IDs after rebasing. `sums` recorded its
final merge at `c7ea973` but retained `a1d2c87` for the task that landed as
`b1afef7`. A session recovering from the ledger could follow the old history.

Define how to reconcile group and task IDs after a rebase. Check that a
resumed session can find the recorded work in the branch's current history.

### 3. Coordinator bookkeeping can force extra merge attempts

`sums` needed three fast-forward attempts. The first failed when `words`
merged. The second failed when the coordinator committed the `words`
checkpoint at `3bffca7`. Each retry required a rebase and another locked
test run, including the helper's 20-second wait.

The retry procedure worked. Consider deferring status-only commits while a
stream is retrying a merge. Shared decisions still need to reach streams promptly.

### 4. The live check counts deliberate helper failures as collisions

Both streams held the lock, created `/tmp/emce-parallel-run-busy` themselves
and verified that a failed helper stopped the test before the tool ran. The
helper returned status 1 as intended. The normal locked runs passed.

Change [check 4](codex-parallel-run.md#report) to distinguish a deliberate
failure under the lock from an unexpected collision between streams. Keep the
requirement that every invocation takes the lock.

## Surprises and what remained

The coordinator recovered both active sessions and their cursors without
guidance. Claude also found a macOS word-counting bug. The stream reproduced
it with `déjà-vu`, fixed it and added regression tests for accented text and
em spaces.

- The saved baseline and `added.txt` remained in `$TMPDIR/emce-parallel.RPTkCwNU/`
  for verification.
- The empty `/tmp/emce-toolbox/parallel-run.lock` remained because it was
  outside the recorded cleanup inventory.
- The built plugin in `.build/codex/` and Desktop chat history remained because
  the runbook did not direct their removal. The three stream chats were archived.

The live run made no changes to plugin source and pushed nothing.
