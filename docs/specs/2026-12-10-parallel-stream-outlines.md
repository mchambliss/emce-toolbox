# Parallel streams: plans cut for streams, outlines written by streams

Status: approved 2026-12-10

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
project manager, and keeps the spec current while it runs. Each stream writes the
full outline for its own scope when it starts, against current code. That spreads
context: no session writes a large parallel wave up front. The spec stays the one
owner of everything streams share, so drift stays bounded.

## Goals

1. When the owner asks for one, a parallel plan is written from the start: a spec
   that cuts the first wave into streams in full and sketches the later ones,
   with seam work first. The design session writes each seam stream's outline
   with it. The cut and the seam outlines are reviewed with the spec.
2. The coordinator is a project manager. It checks the spec, kicks off, holds
   streams, and keeps the spec current: it records interface changes, gives shared
   work an owner, and cuts the next wave at each pause. It approves outlines that
   pass review and stay in scope. It brings the owner each significant scope
   change, and each decision only the owner can make. It writes no design beyond
   keeping the spec current.
3. Every other stream writes its own outline first, in its own file, and has it
   reviewed against the spec and the outlines already approved. It builds only
   once its outline is approved and what it waits for has merged.
4. Drift stays bounded. A stream's outline plans nothing shared, and shared work
   found while outlining goes to the coordinator. Approved outlines reach `main`
   early, so later outlines see them. A revised outline is reviewed again before
   what it changes is built. Where an outline and the spec differ on anything
   streams share, the spec governs.
5. Every reader gets the contracts it works to: a stream gets both the spec's form
   and the streams contract, and a stream's builders get the spec its outline
   builds on.
6. Serial specs and builds pay only the lines that route a parallel request. The
   streams contract loads only for a parallel plan: in the session that writes
   it, the sessions that run it, and its reviews. Asking for a parallel plan
   starts the brainstorm skill, never the coordinator's steps.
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

- A coordinator that writes the design, beyond keeping the spec current.
- A stream outline that plans a shared unit, interface or file the spec doesn't
  hold.
- Parallel rules that load in a serial session or a serial spec's review, beyond
  the lines that route a parallel request.
- Owner interruptions for anything short of a significant scope change or a
  decision only the owner can make.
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
| 2 | A design session | Writes a spec cut for streams and its seam streams' outlines, has them reviewed, sets the status at approval, and ends | The brainstorm skill, with the streams contract |
| 3 | The coordinator | Checks the spec, kicks off, holds, keeps the spec current, cuts each later wave, approves outlines | `steps/parallel.md`, through the reworded `rules.md` row |
| 4 | Each stream | A seam stream builds once woken. Any other writes its outline, has it reviewed, gets approval, merges it, then builds | The coordination rules and the stream-start message |

### The streams contract

A new contract, `contracts/streams.md`, describes two outputs, in the form the
other contracts use.

**A parallel plan** is a spec written for parallel streams from the start, when
the owner asks for one. It holds everything streams share, and a
`## Parallel streams` section in place of full outlines:

- the design, as any spec has;
- the shape of what streams share: each shared unit, interface, data format and
  rule, with its home and the streams that use it;
- the exact values and limits that more than one stream must respect;
- the checks that span streams, and what "finished" means for each wave;
- under `## Parallel streams`, the first wave cut in full, and each later wave
  sketched, roughly what it builds, until it is cut. A full cut holds:
  - each stream's name, the requirements it builds, the files it owns, the shared
    files it adds to and how, the interfaces it provides and uses, and what it
    waits for;
  - every change to a shared seam, such as an interface, a shared unit, a
    generated file or a file several streams need, in a stream that merges before
    the streams that use it: a seam stream. Its outline, a seam outline, is
    written with the cut, in its own file, and the cut points at it. Approving the
    cut approves its seam outlines too, so their status lines change with it;
  - the rest grouped by the code it changes, a whole feature to a stream where it
    can be, so that streams own disjoint files;
  - each stream at most Medium;
  - when the project has no quick way to run one test, or no CI that runs the same
    commands, the stream that sets it up, which merges first;
  - every requirement in exactly one stream.

**A stream's outline** is in its own file, which starts with the four lines under
Exact values. It is a build outline in the form of a spec, for the stream's scope
only. It:

- is at most Medium;
- changes only the files the stream owns, and adds to shared files as the cut says;
- uses the shared units, interfaces and values in the spec, and plans no shared
  unit the spec doesn't hold. A seam outline builds the shared units the cut gives
  it;
- plans no unit that another stream's approved outline already plans, since such
  a unit is shared;
- covers every requirement in its scope.

`contracts/spec.md` keeps one rule on size. Under Waves, "A wave is at most
Medium, or at most Medium per session when the owner has asked for parallel ones.
Only the next wave has a full outline." becomes: "A wave that one session builds
is at most Medium. Only the next wave has a full outline, or, in a parallel plan
the owner asked for, a full cut into streams." The owner's ask stays explicit, so
a serial brainstorm never offers a parallel plan. A parallel wave may hold several
streams of Medium size, and `contracts/streams.md` holds the limit for each.

### What each reader gets

| Reader | Gets | Through |
|---|---|---|
| A design session asked for a parallel plan | The spec contract and the streams contract | Reads from the brainstorm skill |
| The review of a parallel plan, or of a stream's outline | Both contracts | `review-prep` fills `@SPECFORM@` and `@STREAMS@` |
| The coordinator | Both contracts | Reads from `steps/parallel.md` |
| Each stream, the spare too | Both contracts | Its start message names both files' full paths |
| A stream's builders and reviewers | The outline and the spec it builds on, with the outline's line on which governs | The build skill names both in each builder's prompt, and `review-prep` in each prompt's Spec line |

`AGENTS.md`'s "Who gets what" gains the streams contract's row.

### `review-prep`

The existing commands stay the same. `review-prep` tells the cases apart by
reading the file:

- **An outline** is a file whose header, before its first `## ` heading, holds a
  `Spec: <spec path>` line. The path is relative to the top of the working tree.
  - For `review-prep spec --doc <outline>`, the prompt's Spec line names the
    outline and the spec it builds on, and its Scope reads "this outline, against
    the spec it builds on and the outlines approved beside it".
  - For `review-prep branch` and `review-prep group`, when the spec is an outline,
    the Spec line names both the same way. That holds whether the spec comes from
    the ledger or from `--spec`.
  - A `Spec:` path that can't be read fails cleanly.
- **A parallel plan** is a spec that holds a `## Parallel streams` heading.
  - For `review-prep spec --doc <spec>`, the Scope reads "the whole spec, and the
    seam outlines its cut points at". The design session runs this.
  - With `--wave <n>`, the Scope reads "wave <n>'s cut and its seam outlines,
    against the rest of the spec". The coordinator runs this at each pause.
- **A serial spec's** `--wave <n>` Scope takes over what the template's scope
  step says today: "the outline of wave <n>, against the rest of the spec". Each
  scope narrower than the whole spec then says what to check its part against,
  and the template says it nowhere.
- **`@STREAMS@`** holds `contracts/streams.md` for a parallel plan or an outline.
  Otherwise it is set, and empty.

### Procedures

| Change | Files |
|---|---|
| The spec template fills `@STREAMS@` after the form. Its scope step becomes one rule for every scope narrower than the whole spec: check only what the scope names, against what it names, and report on nothing else | `templates/spec-review.md` |
| The trigger row names running an approved spec in parallel sessions, so that a request for a parallel plan goes to brainstorm | `rules.md` |
| When the owner asks for a parallel plan, brainstorm reads the streams contract at the top, beside the spec contract. It commits the seam outlines with the spec, and on approval ends the session in place of loading the build skill, since the owner takes the spec to a coordinator. The status lines change by the contract, as the first wave's outline's do today | `skills/brainstorm/SKILL.md` |
| When the spec is an outline, the build reads the spec it builds on too, and names both in each builder's prompt. The build's name is the outline's file name without `.md`, with no wave added | `skills/build/SKILL.md` |
| A live request asks for a parallel plan, and expects brainstorm and `contracts/streams.md`, and no coordinator's steps. The two parallel requests, this one and "Build $SPEC with parallel sessions", may read `contracts/streams.md`. Any other request that reads it counts it as unasked | `tests/scenarios.sh`, `tests/judge.sh`, `tests/test-scenarios.sh` |
| The coordinator's steps narrow to the project manager's job, below | `steps/parallel.md` |
| Streams write, review and merge their outlines first, and revise them after a change, below | `templates/coordination.md`, `templates/stream-start.md` |
| The parallel sessions rows say that a design session writes the plan and each stream its own outline. The parts table names `contracts/streams.md` | `README.md` |

### The coordinator

- **At the top:** it reads both contracts, `../contracts/spec.md` and
  `../contracts/streams.md` from its own folder. Rereading its steps after a
  compaction rereads them.
- **Before starting:** the checks it has now, with two changes. The spec's status
  must be approved, and it must hold a full cut for the wave under
  `## Parallel streams`. Without either, the coordinator says so and stops. A
  retrofit is the owner's. The check command's row goes: the cut gives that work
  to a stream, by the streams contract, and the cut's review checks it.
- **Kickoff:** the wave's streams, with copies and locks for what tests would
  collide on, and the spare. The owner's go approves the wave's cut and its seam
  outlines, each stream's merges, and the coordinator's approval of outlines that
  pass review and stay in scope. The coordination doc records that go. On it, the
  coordinator sets the status of each seam outline not yet approved, where today
  it sets the wave outline's.
- **Start messages:** each names the full paths of both contracts, and the
  stream's entry in the cut. It copies nothing from the cut.
- **Waking:** at most three streams are busy at once, writing an outline, having
  it reviewed, or building. One that only waits doesn't count, and one not yet
  woken writes nothing. A seam stream builds once woken, since its outline was
  approved with its cut. Any other writes its outline once woken, even when what
  it waits for hasn't merged. Once that has merged, the coordinator wakes it to
  build.
- **Outlines:** the coordinator approves an outline that stays in the stream's
  scope and has no `critical` finding open, without reading the whole of it. It
  decides an open `critical` finding by the standard. For an outline that would
  be larger than Medium, it splits the stream in the cut, and gives the rest to
  another stream or the spare.
- **Shared work found while outlining:** the coordinator records the unit in the
  spec, and gives it to the stream that owns its files, or to the spare. Streams
  that use it wait for it to merge. Who owns or may add to a file is the
  coordinator's call too.
- **A change to the spec,** such as an interface change, stays the coordinator's
  to make, and it tells every stream it touches, as today. What the stream then
  does is in its rules, under A stream.
- **What only the owner can decide** keeps today's bullet, and gains the rest of
  a significant scope change: a requirement changed or dropped. Extra scope,
  which it names already, covers a feature added.
- **At a pause:** the coordinator cuts the next wave from its sketch, by the streams
  contract, with what earlier waves built, and writes its seam outlines. It has
  both reviewed with `review-prep spec --doc "<spec>" --wave <n>` before the next
  kickoff, whose go approves them.
- **The wave's full check** goes to a stream with nothing left, once every other
  has merged, since no cut names one.

What stays:

- The coordinator decides everything else, by the standard.
- The spare, copies and locks, archiving, usage checks, and merges in turn. The
  spare takes ad-hoc fixes, research, or anything else the coordinator hands it.

### A stream

These rules go to streams, in the coordination template, since streams never read
the coordinator's steps.

A seam stream builds from its approved outline once woken. Every other stream:

1. Writes its outline, from the spec's cut, by both contracts. If the outline
   can't keep to the streams contract on size or shared units, the stream asks
   the coordinator before its review.
2. Takes what is new on `main` just before its review, so that the review sees
   every outline approved so far. Has the outline reviewed with
   `review-prep spec --doc "<outline>"`, and handles the findings as for a spec.
3. Asks the coordinator for approval. The message holds what a spec's handover
   lists about its findings, and confirms that the outline stays in the stream's
   scope. On approval, the stream sets the status line, commits, and merges to
   `main` at once, while its branch holds nothing but its outline. No branch
   review, since no code moves.
4. Builds with the build skill, taking the outline as its spec, once what it waits
   for has merged.

When the coordinator changes what an outline relies on, such as an interface or
the work the stream is given:

- Before it builds, the stream revises its outline, has it reviewed again, gets
  approval, and merges it again.
- While it builds, it takes the change by the rebase rule, between groups. Where
  the change touches a group it hasn't built, it revises that part of its outline
  on its branch, has it reviewed with `review-prep spec --doc`, and gets approval
  before that group builds. Nothing reaches `main` early.

The coordination and stream-start templates change to fit:

- The coordinator owns `docs/build/` except the outlines and the reports. A stream
  may touch its own outline.
- The stream table holds each stream's session, outline and status. What a stream
  owns, adds to and waits for stays in the spec's cut. Neither the table nor the
  start message copies it, and the "Shared files" table goes, since the cut says
  how to add to each shared file.
- A waiting stream and the spare read the coordination doc and the spec, since
  there is no wave outline.
- The spare's start message says it takes ad-hoc fixes, research, or anything
  else the coordinator hands it.
- "When the coordinator asks for a follow-up or the next wave's outline" drops the
  outline. "Writes the next wave's outline | Skip that" stays.

## The owner's decisions

- 2026-12-10: approach B.
- 2026-12-10: a plan is written for parallel streams from the start. A spec
  without a cut stops the coordinator. A retrofit is a focused effort the owner
  guides.
- 2026-12-10: the design session ends at approval, and the owner takes the spec to
  a coordinator.
- 2026-12-10: each stream writes its own outline first, except a seam stream,
  whose outline the design session writes, in its own file, reviewed and approved
  with the spec.
- 2026-12-10: the coordinator approves outlines that pass review and stay in
  scope, and brings significant scope changes to the owner. What only the owner
  can decide still goes to the owner.
- 2026-12-10: the coordinator decides, by the standard, a `critical` finding still
  open on an outline after its last review round, so that a stream doesn't stall
  while the owner is away.
- 2026-12-10: the coordinator keeps the spec current while the run is in flight,
  and that includes cutting the next wave at each pause.
- 2026-12-10: the spare is for ad-hoc fixes, research, or anything else the
  coordinator hands it.
- 2026-12-10: the three gap fixes: approved outlines merge to `main` early, a stream
  revises its outline after an interface change, and brainstorm ends at approval
  for a parallel plan.

## My own calls

- The streams contract is a contract: design sessions, spec reviewers, the
  coordinator and streams all work to it.
- An outline lives in `docs/build/outlines/`, beside the coordination doc and
  reports. Each stream owns its own file.
- The outline's header carries the rule on which file governs, so builders and
  reviewers who read the outline get it, and no procedure repeats it.
- `review-prep` tells an outline and a parallel plan apart by their text, a
  `Spec:` line and a `## Parallel streams` heading. No new flag, so the commands
  agents already use stay the same. The heading's name keeps a serial spec about
  media or event streams from matching.
- A stream's build takes its outline as its spec. No script reads groups, so the
  ledger needs no new line.
- Seam work goes in "a stream that merges before the streams that use it", which
  allows more than one.
- A revised outline is reviewed again before what it changes is built, on the
  branch for a stream already building, so build commits never reach `main`
  before their branch review.
- At a pause, the coordinator writes the next wave's seam outlines with its cut,
  so that their reviews stay out of the critical path, as the first wave's do.
- An updated cut gets a spec review before the next kickoff, as the first cut did.
- A significant scope change means a requirement changed, or a feature added or
  dropped. Giving shared work or a dead stream's scope to a stream or the spare is
  the coordinator's call. Today's rule for what only the owner can decide stays,
  and significant scope changes join its bullet, since both reach the owner the
  same way.
- A parallel plan's review covers the seam outlines its cut points at, through
  its scope, rather than one review per outline.
- Outlines reviewed at the very same time can't see each other, and taking `main`
  just before review only narrows that. A unit two of them plan usually surfaces
  in the later branch review. It can slip through when both branch reviews finish
  before either stream merges, since the later merge then runs only the tests. The
  owner's first parallel run checks for it.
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

- **`contracts/streams.md`:** a parallel plan and a stream's
  outline. Task 1.1 writes it.
- **`review-prep`'s outline rule:** one function reads an outline's `Spec:` line.
  The spec, branch and group modes use it. It also decides `@STREAMS@`. Task 1.2.
- **The outline file:** its path and its four header lines, under Exact values.
  Design sessions, the coordinator and streams write it, `review-prep` and the
  build skill read it, and the coordinator approves it.
- **New rules and their owners:** what a parallel plan and an outline hold,
  `contracts/streams.md`; the coordinator's job, `steps/parallel.md`; a stream's
  steps for its outline, `templates/coordination.md` and
  `templates/stream-start.md`.
- **Large files:** none. `steps/parallel.md` loses its cut section.
- **Tests** use temporary repositories, as `tests/test-review-prep.sh` does now.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `contracts/streams.md`. The sentence in `contracts/spec.md`. The row in "Who gets what" | `contracts/streams.md`, `contracts/spec.md`, `AGENTS.md` |
| 1.2 | `review-prep`'s outline rule and `@STREAMS@`. The spec template's fill and scope step | `bin/review-prep`, `templates/spec-review.md`, `tests/test-review-prep.sh` |
| 2.1 | The coordinator's steps | `steps/parallel.md` |
| 2.2 | The stream's steps, its start message, and the coordination template's ownership and table | `templates/coordination.md`, `templates/stream-start.md`, `tests/test-git-steps.sh` if its commands change |
| 2.3 | The trigger row, brainstorm's lines for a parallel plan, the build skill reading an outline, and the live request and its judge | `rules.md`, `skills/brainstorm/SKILL.md`, `skills/build/SKILL.md`, `tests/scenarios.sh`, `tests/judge.sh`, `tests/test-scenarios.sh` |
| 2.4 | `README.md`, version 0.4.0, and the sweep | `README.md`, `.claude-plugin/plugin.json` |

Group 1 is the contract and its delivery, and passes its checks alone. Group 2's
tasks share the parallel procedures and the words they use.

### Marked risks

None.

### Exact values

- `contracts/streams.md`, and `## Parallel streams` as the section's heading.
- The outline's path: `docs/build/outlines/wave-<n>-<stream>.md`.
- Its first four lines:

  ```text
  # Outline: <stream>, wave <n>
  Spec: <spec path>
  Status: draft
  Where this outline and the spec differ on anything streams share, the spec governs.
  ```

  Once approved, the status reads `Status: approved <date>`.
- The build's name for an outline: its file name without `.md`, such as
  `wave-1-api`.
- The fill: `@STREAMS@`, from `contracts/streams.md`.
- The outline review's scope: "this outline, against the spec it builds on and the
  outlines approved beside it".
- A parallel plan's review scopes: "the whole spec, and the seam outlines its cut
  points at", and with `--wave <n>`, "wave <n>'s cut and its seam outlines,
  against the rest of the spec".
- A serial spec's `--wave <n>` scope: "the outline of wave <n>, against the rest
  of the spec".
- The failure for an unreadable `Spec:` path: `fail cannot read <full path>`.
- The startup text stays within 6,600 characters.
- Version: `0.4.0`.

### Checks

| Requirement | Check |
|---|---|
| A parallel plan's spec review holds the streams contract, and a serial spec's doesn't | `tests/test-review-prep.sh` |
| A parallel plan's review has the seam-outline scope, and with `--wave` the cut's scope. A serial spec's `--wave` scope says what to check the outline against | `tests/test-review-prep.sh` |
| An outline's spec review names the outline and its spec, has the outline scope, and holds both contracts | `tests/test-review-prep.sh` |
| Branch and group prompts name the outline and its spec, whether it comes from the ledger or from `--spec` | `tests/test-review-prep.sh` |
| An unreadable `Spec:` path fails with one line, exit 1, and no prompt written | `tests/test-review-prep.sh` |
| The streams contract is neutral and in "Who gets what" | `tests/test-layers.sh` |
| Every path the new text names exists | `tests/test-names.sh` |
| The commands in the coordination text work | `tests/test-git-steps.sh` |
| The reworded row fits the budget | `test_startup_text_budget` |
| A request for a parallel plan starts brainstorm and reads the streams contract. Only the two parallel requests may read it | The live request, an agent run for the owner. Its judge tests in `tests/test-scenarios.sh` |
| One source | The sweep |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep** joins each file's lines and searches `rules.md`, `habits.md`,
`contracts`, `harness`, `agents`, `skills`, `steps` and `templates`:

| Search | Result |
|---|---|
| `merges before the streams that use it` | `contracts/streams.md` only |
| `at most Medium` | `contracts/spec.md` for a wave that one session builds, and `contracts/streams.md` for a stream and an outline |
| `the spec governs` | `contracts/streams.md` only |
| `docs/build/outlines/` | `contracts/streams.md` only |
| `at most three` | `steps/parallel.md` only |
| `reviewed again` | `templates/coordination.md` only |
| `## Streams` | Only the stream table's heading, in `templates/coordination.md` |
| `extra scope, a shortcut` | `steps/parallel.md` only |
| `parallel plan the owner asked for` | `contracts/spec.md` only |
| `Cut the wave into streams` | Nothing |
| `the next wave's outline` | Only "Writes the next wave's outline \| Skip that", in `templates/coordination.md` |
| `Parallel sessions` in `rules.md` | Nothing: the row names running a spec in parallel sessions |

**Finished** means every task is committed, the checks above pass, and the version
is 0.4.0.

**Hand checks, for the owner:**

- Run the new live request with `tests/scenarios.sh --scenario <its name>`, and
  the rest of `--scenario requests`. Expected: the new request starts brainstorm
  and reads the streams contract, only the two parallel requests read it, and
  none reads the coordinator's steps unasked.
- The first real parallel run. Expected: the design session writes the first cut
  and its seam outlines, seam streams build at once, each other stream writes and
  merges its outline before it builds, the coordinator cuts the next wave at the
  pause, and outlines don't plan the same unit twice.

### Inputs most likely to break it

| Input | Test |
|---|---|
| An outline whose `Spec:` path is missing or unreadable | One `fail` line, exit 1, nothing written |
| A `Spec:` line after the first `## ` heading, in a serial spec's text | Not an outline: the prompt is a whole-spec review |
| A serial spec with a `## Streams` heading, or that mentions streams in prose | `@STREAMS@` stays empty, and the prompt still writes |
| A spec path with spaces or `&` in the `Spec:` line | The prompt names it as written |
| A ledger whose spec is an outline, run from a subfolder | The prompt's Spec line holds both full paths |
| `review-prep branch --spec <outline>` with no ledger | The prompt's Spec line names the outline and its spec |
| `review-prep spec --doc <parallel plan> --wave 2` | The Scope names wave 2's cut and its seam outlines |
