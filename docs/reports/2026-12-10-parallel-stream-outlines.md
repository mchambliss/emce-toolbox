# Closing report: parallel stream outlines

Spec: `docs/specs/2026-12-10-parallel-stream-outlines.md`
Branch: `2026-12-10-parallel-stream-outlines`: 14 build commits on `main`'s `7a179da`, ending at `6a2d4a0`, then this report
Version: 0.4.0

## Needs your attention

**Rulings and open findings:** none. Every finding was fixed.

**Ideas, not acted on:**

- **Wake seam streams first.** At kickoff, nothing says to wake seam streams before
  the others, so three outlining streams could delay the seams everyone waits on.
  Nothing gets stuck, since a waiting stream doesn't count as busy. My view: add a
  line to "Waking" if your first parallel run shows the delay.
- **Old outlines at fixed paths.** Outlines live at
  `docs/build/outlines/wave-<n>-<stream>.md`, and nothing clears them after a run.
  A later plan's `wave-1-api.md` would meet an earlier plan's. My view: low cost,
  since each outline's `Spec:` line names its own spec. Clear the folder between
  plans for now, and give each plan its own folder if it bites.

**Deferred work:** none. Every task was built.

## What was built

A parallel plan is now a spec cut into streams from the start, and each stream
writes its own outline before it builds.

- **`contracts/streams.md`:** what a parallel plan and a stream's outline must be.
  It holds the full cut, seam streams and seam outlines, the size limit per stream,
  and the outline's path and four header lines.
- **`contracts/spec.md`:** "A wave that one session builds is at most Medium",
  with the full cut as the parallel case.
- **`review-prep`:**
  - It spots an outline by its `Spec:` line, and names both the outline and its
    spec in spec, branch and group prompts.
  - It spots a parallel plan by its `## Parallel streams` heading.
  - It gives each case its scope, and fills `@STREAMS@` for both.
  - A serial spec's prompt is unchanged apart from the shared scope rule.
- **The coordinator** (`steps/parallel.md`) is a project manager:
  - It checks for an approved spec with a full cut, or stops.
  - It keeps at most three streams busy at once.
  - It approves in-scope outlines that passed review, keeps the spec current, and
    cuts the next wave at each pause.
- **Streams** (`templates/coordination.md`, `templates/stream-start.md`):
  - Each writes its outline, has it reviewed, gets approval, and merges it to
    `main` before it builds.
  - It revises the outline after a change to what it relies on.
  - Start messages name both contracts.
- **Routing:** the `rules.md` row now reads "Running an approved spec in parallel
  sessions". Brainstorm reads the streams contract for a parallel plan, commits the
  seam outlines, and ends at approval. The build skill builds an outline as its
  spec.
- **The live request `parallel-plan`:** a new request with judge tests. Only it and
  the parallel build may read `contracts/streams.md`.
- **README and version:** the README describes the new flow, and the version is
  0.4.0.

**Changes from the spec:**

- **Spec review template:** step 4 now checks against "any contract that follows
  the form" as well. Without it, no step told a reviewer to use the streams
  contract. The wording is neutral, so serial reviews stay free of parallel words.
- **Parallel-plan detection:** `review-prep` ignores a `## Parallel streams` line
  inside fenced code. A serial spec that quotes the heading would otherwise get a
  parallel plan's review.
- **At a pause:** the coordinator puts the next cut's declined and open review
  findings in the checkpoint, so you see them before your go approves the cut.
- **Waking after a merge:** the streams that waited go through the waking rules too,
  so the cap of three and the 80% usage stop hold.
- **The 80% usage check** moved into "Waking", so it covers every wake.
- **Start messages:** they carry the two contracts' full paths as placeholders,
  which the coordinator fills from the files it read.
- **README:** the parallel sessions row became two rows, one for writing a plan and
  one for running it.
- **`review-prep spec --doc <outline> --wave <n>`** keeps the outline's scope. The
  spec was silent on this case.
- **Tests:**
  - `tests/test-git-steps.sh` runs the two new review commands from the text.
  - `tests/test-names.sh` checks both paths when the text names two files
    together.

## Hand checks

| Check | Expected |
|---|---|
| `tests/scenarios.sh --scenario parallel-plan` | It starts brainstorm and reads `contracts/streams.md`, never `steps/parallel.md`, within its 8 turns |
| `tests/scenarios.sh --scenario requests` | Only `parallel-plan` and `parallel` read `contracts/streams.md`. "Build $SPEC with parallel sessions." still reaches `steps/parallel.md` |
| The first real parallel run | The design session writes the first cut and its seam outlines. Seam streams build at once. Each other stream writes and merges its outline before it builds. The coordinator cuts the next wave at the pause. No two outlines plan the same unit |

## Risks

| Risk | Check that settles it |
|---|---|
| A stream whose context is compacted while it writes its outline has no ledger yet, so the hook's reminder doesn't point it back at the coordination doc and the contracts | In the first parallel run, see whether a stream compacted during its outline review rereads them |
| Outlines reviewed at the same time can't see each other, so two may plan the same unit. Both branch reviews can then finish before either merges | The first parallel run |
| The shared repository's other harness must fill `@STREAMS@`, or its spec reviews break, since `templates/spec-review.md` is a shared file | When Antigravity joins the shared repository, run its spec review on a serial spec and on a parallel plan |
| The fenced-code check toggles on every fence line, so a `~~~` line inside a fenced code block would throw it off | Unlikely in a spec. No check needed unless it shows up |

## Friction

- **Task 1.1's commit fails one test on its own.** The layers test requires every
  contract to reach a reader, and the fill that delivers `contracts/streams.md`
  came in task 1.2. It cost nothing here. An outline that splits a new contract
  from its delivery could put both in one task.
- **The spec's sweep didn't say whether its searches are case-sensitive.** A
  case-blind `Parallel sessions` search matches the new row. The builder worked it
  out and reworded one line, at the cost of one commit. A sweep table could state
  it.

## Reviews

Group 1: one round, Claude. Group 2: two rounds, Claude. Branch: two rounds, Gemini
and Claude. No reviewer failed.
