# Parallel streams: plans cut for streams, outlines written by streams

Status: draft

## Intent and why

Parallel sessions rarely run in parallel. In one project, a coordinator
judged six of eight waves "better run as single sequential sessions", because
"each wave is already scoped to Medium size" and its work "converges on the same
shared seams". Its reasoning was sound for the plan it had. The plan was cut for
one session at a time:

- A wave is at most Medium unless the owner asked for parallel sessions before
  the spec was written, and the coordinator gets "fewest streams" and "a whole
  feature, at most Medium" per stream. One stream nearly always wins.
- Waves are cut by theme, so each touches every shared seam. Nothing plans the
  cut that frees them: every change to a seam in one stream that merges first,
  then the rest side by side.
- The outline lists groups "in order", for one builder at a time.

The owner's flow puts planning where it belongs. A design session writes a spec
cut for parallel streams from the start, and ends. A coordinator runs it as a
project manager. Each stream writes the full outline for its own scope, when it
starts, against current code. That spreads context: no session writes a large
parallel wave up front. The spec stays the one owner of everything streams share,
so drift stays bounded.

## Goals

1. A plan for parallel streams is written for them from the start. Its spec holds
   the cut: each stream's scope, owned files, interfaces and waits, with seam work
   first. The cut is reviewed with the spec.
2. The coordinator is a project manager. It checks the cut, kicks off, holds
   streams, records interface changes in the spec, approves outlines that pass
   review and stay in scope, and brings significant scope changes to the owner.
   It never writes or re-cuts the plan.
3. Each stream writes its own outline first, in its own file, and has it reviewed
   against the spec and the outlines already approved. It builds only once the
   outline is approved and what it waits for has merged.
4. Drift stays bounded. A stream's outline plans nothing shared. Approved outlines
   reach `main` early, so later outlines see them. An interface change reaches each
   affected stream before it builds what the change touches.
5. Every reader gets the contracts it works to: a stream gets both the spec's form
   and the streams contract, and a stream's builders get the spec its outline
   builds on.
6. Serial specs and builds pay nothing. The streams contract loads only when the
   owner asks for a parallel plan, or when a review is of one. Asking for a
   parallel plan starts the brainstorm skill, never the coordinator's steps.
7. Version 0.4.0.

## Non-goals

- The Antigravity plugin. It takes this through the shared repository.
- Retrofitting a spec written for one session. That is a focused effort the owner
  guides.
- Contract sessions and rounds of collected needs. The spec's shape fixes shared
  interfaces before any stream plans.
- Changes to serial builds, beyond the build skill reading an outline file.
- A live test of a whole parallel run. None exists today.

## Anti-goals

- A coordinator that writes, cuts or re-cuts the plan.
- A stream outline that plans an interface, a shared unit or a file another stream
  could need.
- Parallel text that loads in a serial session or a serial spec's review.
- Owner interruptions for anything short of a significant scope change.
- Build commits on `main` before their branch review.

## Constraints

- `AGENTS.md`: the layers, one source, plain Markdown contracts, contracts and
  harness files that name no plugin file, bash 3.2 and Linux.
- The startup text is 6,555 of its 6,600-character budget.
- Parallel sessions are an optional feature. `rules.md` keeps only its trigger.
- Only the coordinator edits the spec and the coordination doc.

## Approaches

| | Approach | Verdict |
|---|---|---|
| A | One wave outline cut into streams, written up front | Rejected: one session writes a large outline, against code that earlier streams will change |
| B | The spec owns everything shared and holds the cut; each stream writes its own outline | Picked by the owner |
| C | Another plugin's model: slice a design spec; slices plan alone; a contract session fixes interfaces | Rejected: nothing shared is fixed before slices plan, and it rebuilds what the spec's shape already does |

## Design

### Today

Brainstorm writes the spec and the first wave's outline. The coordinator cuts
that outline into streams, by `steps/parallel.md`, and each stream builds its
groups with the build skill. At a pause, a stream with nothing left writes the next
wave's outline into the spec. The `rules.md` row "Parallel sessions" leads to the
coordinator's steps.

### The flow

| Step | Who | Does | Plugin text |
|---|---|---|---|
| 1 | The owner | Writes the requirements | None |
| 2 | A design session | Writes a spec cut for streams, has it reviewed, and ends at approval | The brainstorm skill, with the streams contract |
| 3 | The coordinator | Checks the cut, kicks off, holds, records changes, approves outlines | `steps/parallel.md`, through the reworded `rules.md` row |
| 4 | Each stream | Writes its outline, has it reviewed, gets approval, merges it, then builds | The coordination rules and the stream-start message |

### The streams contract

A new contract, `contracts/streams.md`, describes two outputs, in the form the
other contracts use.

**A plan for parallel streams** is written for them from the start. Its spec holds
everything streams share, and a `## Streams` section in place of full outlines:

- the design, as any spec has;
- the shape of what streams share: each shared unit, interface, data format and
  rule, with its home and the streams that use it;
- the exact values and limits that more than one stream must respect;
- the checks that span streams, and what "finished" means for each wave;
- under `## Streams`, for each wave:
  - each stream's name, the requirements it builds, the files it owns, the shared
    files it adds to and how, the interfaces it provides and uses, and what it
    waits for;
  - every change to a shared seam, such as an interface, a shared unit, a
    generated file or a file several streams need, in a stream that merges before
    the streams that use it;
  - the rest grouped by the code it changes, a whole feature to a stream where it
    can be, so that streams own disjoint files;
  - each stream at most Medium;
  - when the project has no quick way to run one test, or no CI that runs the same
    commands, the stream that sets it up, which merges first;
  - one named stream that runs the full check after every other has merged;
  - every requirement in exactly one stream.

**A stream's outline** is written by the stream, in its own file, which starts
with the three lines under Exact values. It is a build outline in the spec's form,
for that stream's scope only. It holds the shape of the stream's own units, its
groups and tasks, its checks, its values and limits, its marked risks and its
inputs. It:

- changes only the files the stream owns, and adds to shared files as the cut says;
- uses only the shared units, interfaces and values in the spec, and plans none
  that another stream could need;
- plans no unit that another stream's approved outline already plans. Such a unit
  is shared, and goes to the spec;
- covers every requirement in its scope.

`contracts/spec.md` keeps one rule on size and gains one sentence. Under Waves,
"A wave is at most Medium, or at most Medium per session when the owner has asked
for parallel ones" becomes: "A wave that one session builds is at most Medium. A
plan for parallel streams gives each wave's streams instead of a full outline, and
each stream writes its own." A parallel wave may hold several streams of Medium
size, and `contracts/streams.md` holds the limit for each.

### What each reader gets

| Reader | Gets | Through |
|---|---|---|
| A design session asked for a parallel plan | The spec contract and the streams contract | Reads from the brainstorm skill |
| The review of a parallel plan, or of a stream's outline | Both contracts | `review-prep` fills `@SPECFORM@` and `@STREAMS@` |
| The coordinator | Both contracts | Reads from `steps/parallel.md` |
| Each stream | Both contracts | Its start message names both files' full paths |
| A stream's builders | The outline and the spec it builds on | The build skill names both in each builder's prompt |

`AGENTS.md`'s "Who gets what" gains the streams contract's row.

### `review-prep`

The existing commands stay the same. `review-prep` tells the cases apart by
reading the file:

- **An outline** is a file whose header, before its first `## ` heading, holds a
  `Spec: <spec path>` line. The path is relative to the top of the working tree.
  - For `review-prep spec --doc <outline>`, the prompt's Spec line names the
    outline and the spec it builds on, and its Scope reads "this outline, against
    the spec it builds on and the outlines approved beside it".
  - For `review-prep branch` and `review-prep group`, when the ledger's spec is an
    outline, the Spec line names both the same way.
  - A `Spec:` path that can't be read fails cleanly.
- **`@STREAMS@`** holds `contracts/streams.md` when the reviewed spec holds a
  `## Streams` heading, or is an outline. Otherwise it is set, and empty.

### Procedures

| Change | Files |
|---|---|
| The spec template fills `@STREAMS@` after the form. Its scope step covers any outline: check it against the spec it belongs to, and report on nothing else | `templates/spec-review.md` |
| The trigger row names running an approved spec in parallel sessions, so that a request for a parallel plan goes to brainstorm | `rules.md` |
| When the owner asks for a plan for parallel streams, brainstorm also reads the streams contract. On approval it ends the session, since the owner takes the spec to a coordinator | `skills/brainstorm/SKILL.md` |
| When the spec is an outline, the build reads the spec it builds on too, and names both in each builder's prompt. The build's name is the outline's file name without `.md`, with no wave added | `skills/build/SKILL.md` |
| A live request asks for a parallel plan, and expects brainstorm and no coordinator's steps | `tests/scenarios.sh`, and `tests/test-scenarios.sh` if a count it pins changes |
| The coordinator's steps narrow to the project manager's job, below | `steps/parallel.md` |
| Streams write, review and merge their outlines first, below | `templates/coordination.md`, `templates/stream-start.md` |
| The parallel sessions rows say that a design session writes the plan, and that each stream writes its own outline. The parts table names `contracts/streams.md` | `README.md` |

### The coordinator

- **Before starting:** the checks it has now, with two changes. The spec must hold
  a `## Streams` cut for the wave. A project with no check command must have a
  stream in the cut that sets one up. Without either, the coordinator says so and
  stops. A retrofit is the owner's.
- **Kickoff:** the wave's streams from the cut, as a table, with copies and locks
  for what tests would collide on, and the spare. The owner's go approves the cut,
  each stream's merges, and the coordinator's approval of outlines that pass review
  and stay in scope. The coordination doc records that go.
- **Waking:** three streams work at once, as now. A stream writes its outline once
  woken, even when what it waits for hasn't merged yet. A stream not yet woken
  writes nothing.
- **Outlines:** a stream messages when its outline review is clean and confirms its
  scope. The coordinator approves it without reading the whole outline. An outline
  that needs a shared change comes to the coordinator first.
- **Interface changes:** the coordinator records each in the spec and tells every
  affected stream.
  - A stream that hasn't started building revises its outline, has it reviewed
    again, gets approval, and merges it again before it builds.
  - A stream already building takes the change by the rebase rule, between groups.
    Where the change touches a group it hasn't built, it revises that part of its
    outline on its branch, and that group's review checks it.
- **Holds:** a stream builds only after what it waits for has merged.
- **Significant scope changes** go to the owner, through the checkpoint and a
  notification: a requirement changed, a feature added or dropped, or work moved
  between live streams. Giving a dead stream's whole scope to the spare is the
  coordinator's call. The coordinator decides the rest, by the standard.
- **At a pause:** no outline is written. The next wave's streams write their own.
  The coordinator changes the next wave's cut only to record decisions made during
  the build. Anything more goes to the owner.

What stays: the stream table, spares, copies and locks, archiving, usage checks,
merges in turn, and the full check at the finish line.

### A stream

1. Writes its outline, from the spec's cut, by both contracts.
2. Takes what is new on `main` just before its review, so that the review sees
   every outline approved so far. Has the outline reviewed with
   `review-prep spec --doc "<outline>"`, and handles the findings as for a spec.
3. Messages the coordinator for approval. On approval, it sets the status line,
   commits, and merges to `main` at once, while its branch holds nothing but its
   outline. No branch review, since no code moves.
4. Builds with the build skill, taking the outline as its spec, once what it waits
   for has merged.

The coordination template changes to fit:

- The coordinator owns `docs/build/` except the outlines and the reports. A stream
  may touch its own outline.
- The stream table's Groups column becomes the stream's outline.
- A waiting stream and the spare read the coordination doc and the spec, since
  there is no wave outline.
- "When the coordinator asks for a follow-up or the next wave's outline" drops the
  outline. "Writes the next wave's outline | Skip that" stays.

## The owner's decisions

- 2026-12-10: approach B.
- 2026-12-10: a plan is written for parallel streams from the start. A spec
  without a cut stops the coordinator. A retrofit is a focused effort the owner
  guides.
- 2026-12-10: the design session ends at approval, and the owner takes the spec to
  a coordinator. The coordinator doesn't write the plan.
- 2026-12-10: each stream writes its own outline first.
- 2026-12-10: the coordinator approves outlines that pass review and stay in
  scope, and brings significant scope changes to the owner.
- 2026-12-10: the three gap fixes: approved outlines merge to `main` early, a stream
  revises its outline after an interface change, and brainstorm ends at approval
  for a parallel plan.

## My own calls

- The streams contract is a contract: design sessions, spec reviewers, the
  coordinator and streams all work to it.
- An outline lives in `docs/build/outlines/`, beside the coordination doc and
  reports. Each stream owns its own file.
- `review-prep` tells an outline and a parallel plan apart by their text, a
  `Spec:` line and a `## Streams` heading. No new flag, so the commands agents
  already use stay the same.
- A stream's build takes its outline as its spec. No script reads groups, so the
  ledger needs no new line.
- Seam work goes in "a stream that merges before the streams that use it", which
  allows more than one.
- A revised outline is reviewed again before a stream builds. A stream already
  building revises on its branch instead, so that build commits never reach
  `main` before their branch review.
- Outlines reviewed at the very same time still can't see each other. Taking `main`
  just before review narrows that. A unit two of them plan surfaces in the later
  branch review, as a copy of code already on `main`.
- "Significant" means a requirement changed, a feature added or dropped, or work
  moved between live streams.
- The `rules.md` row is reworded within the startup budget.
- Version 0.4.0, since parallel sessions work differently.

## Outside facts

None new. The coordinator keeps using the app's session tools as it does now.

## Left to the builder

- Wording, and the order of sections inside the streams contract and the
  coordinator's steps.
- How `review-prep` finds the header's end.
- The wording of the new live request.
- Test helpers, in the patterns the test files use now.

## Build outline

**Size:** Medium, 6 tasks, one wave.

### Shape

- **`contracts/streams.md`:** the plan for parallel streams and a stream's
  outline. Task 1.1 writes it.
- **`review-prep`'s outline rule:** one function reads an outline's `Spec:` line.
  The spec, branch and group modes use it. It also decides `@STREAMS@`. Task 1.2.
- **The outline file:** its path and its three header lines, under Exact values.
  Streams write it, `review-prep` and the build skill read it, and the coordinator
  approves it.
- **New rules and their owners:** what a parallel plan and an outline hold,
  `contracts/streams.md`; the coordinator's job, `steps/parallel.md`; a stream's
  first steps, `templates/coordination.md` and `templates/stream-start.md`.
- **Large files:** none. `steps/parallel.md` loses its cut section.
- **Tests** use temporary repositories, as `tests/test-review-prep.sh` does now.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `contracts/streams.md`. The sentence in `contracts/spec.md`. The row in "Who gets what" | `contracts/streams.md`, `contracts/spec.md`, `AGENTS.md` |
| 1.2 | `review-prep`'s outline rule and `@STREAMS@`. The spec template's fill and scope step | `bin/review-prep`, `templates/spec-review.md`, `tests/test-review-prep.sh` |
| 2.1 | The coordinator's steps | `steps/parallel.md` |
| 2.2 | The stream's steps, its start message, and the coordination template's ownership and columns | `templates/coordination.md`, `templates/stream-start.md`, `tests/test-git-steps.sh` if its commands change |
| 2.3 | The trigger row, brainstorm's trigger, the build skill reading an outline, and the live request | `rules.md`, `skills/brainstorm/SKILL.md`, `skills/build/SKILL.md`, `tests/scenarios.sh`, `tests/test-scenarios.sh` |
| 2.4 | `README.md`, version 0.4.0, and the sweep | `README.md`, `.claude-plugin/plugin.json` |

Group 1 is the contract and its delivery, and passes its checks alone. Group 2's
tasks share the parallel procedures and the words they use.

### Marked risks

None.

### Exact values

- `contracts/streams.md`, and `## Streams` as the section's heading.
- The outline's path: `docs/build/outlines/wave-<n>-<stream>.md`.
- Its first three lines:

  ```text
  # Outline: <stream>, wave <n>
  Spec: <spec path>
  Status: draft
  ```

  Once approved, the status reads `Status: approved <date>`.
- The build's name for an outline: its file name without `.md`, such as
  `wave-1-api`.
- The fill: `@STREAMS@`, from `contracts/streams.md`.
- The outline review's scope: "this outline, against the spec it builds on and the
  outlines approved beside it".
- The failure for an unreadable `Spec:` path: `fail cannot read <full path>`.
- The startup text stays within 6,600 characters.
- Version: `0.4.0`.

### Checks

| Requirement | Check |
|---|---|
| A parallel plan's spec review holds the streams contract, and a serial spec's doesn't | `tests/test-review-prep.sh` |
| An outline's spec review names the outline and its spec, has the outline scope, and holds both contracts | `tests/test-review-prep.sh` |
| Branch and group prompts from a stream's ledger name the outline and its spec | `tests/test-review-prep.sh` |
| An unreadable `Spec:` path fails with one line, exit 1, and no prompt written | `tests/test-review-prep.sh` |
| The streams contract is neutral and in "Who gets what" | `tests/test-layers.sh` |
| Every path the new text names exists | `tests/test-names.sh` |
| The commands in the coordination text work | `tests/test-git-steps.sh` |
| The reworded row fits the budget | `test_startup_text_budget` |
| A request for a parallel plan starts brainstorm and reads no coordinator's steps | The live request, an agent run for the owner. Its judge tests in `tests/test-scenarios.sh` |
| One source | The sweep |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep** joins each file's lines and searches `rules.md`, `habits.md`,
`contracts`, `harness`, `agents`, `skills`, `steps` and `templates`:

| Search | Result |
|---|---|
| `merges before the streams that use it` | `contracts/streams.md` only |
| `at most Medium` | `contracts/spec.md` for a wave that one session builds, and `contracts/streams.md` for a stream |
| `docs/build/outlines/` | `contracts/streams.md`, and the procedures that name the file |
| `Cut the wave into streams` | Nothing |
| `the next wave's outline` | Only "Writes the next wave's outline \| Skip that", in `templates/coordination.md` |
| `Parallel sessions` in `rules.md` | Nothing: the row names running a spec in parallel sessions |

**Finished** means every task is committed, the checks above pass, and the version
is 0.4.0.

**Hand checks, for the owner:**

- Run the new live request with `tests/scenarios.sh --scenario <its name>`.
  Expected: brainstorm starts, and the coordinator's steps aren't read.
- The first real parallel run. Expected: the design session writes a cut, the
  coordinator kicks off without re-cutting, each stream writes and merges its
  outline before it builds, and outlines don't plan the same unit twice.

### Inputs most likely to break it

| Input | Test |
|---|---|
| An outline whose `Spec:` path is missing or unreadable | One `fail` line, exit 1, nothing written |
| A `Spec:` line after the first `## ` heading, in a serial spec's text | Not an outline: the prompt is a whole-spec review |
| A serial spec that mentions streams in prose, with no `## Streams` heading | `@STREAMS@` stays empty, and the prompt still writes |
| A spec path with spaces or `&` in the `Spec:` line | The prompt names it as written |
| A ledger whose spec is an outline, run from a subfolder | The prompt's Spec line holds both full paths |
