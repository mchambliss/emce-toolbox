# Waved specs in parts, read by scope

Status: approved 2026-12-14

## Intent and why

In a build in waves, every builder and code reviewer reads the whole spec, though
each works on one wave or one stream. The owner's parallel plan reached 164 KB,
about 48,000 tokens, by its fourth wave:

- About 135 sessions in waves 3 and 4 each read it in four parts, and a stream's
  lead read it again after each of 22 compactions.
- Nine of ten outside reviewers hit Claude Code's limit on one read of a file, and
  three of them hit it twice.
- A stream's builder needed about a fifth of it.
- Stream outlines grew to 25–60 KB, partly by restating the plan's intent, goals
  and design.
- At a pause, `steps/parallel.md` keeps all but the finished wave's cut, so the
  plan only grows. Over half of its 29 KB of outside facts served finished waves,
  and so did about 20 KB of its 28 KB of shared units.

## Goals

1. A builder, a group or branch reviewer, and a lead resuming a build read the
   wave's outline, the spec's main file and only the parts the outline names.
2. The planner decides how to split the spec and what each file looks like.
   Scripts read only paths.
3. Once waves have landed, what only they used leaves the spec.
4. An outline holds only what its build needs, and restates nothing of the spec.
5. These hold for every spec built in waves, by one session or in parallel.
6. Every spec and outline stays brief where it has grown most: a table's cell
   holds a phrase or a few sentences, never paragraphs.

## Non-goals

- Small and Medium specs that one session builds in one go, which stay one
  file. Every parallel plan is built in waves, so every one is in parts.
- A size limit on a spec.
- Narrowing what a builder reads inside its outline, such as only its own group.
- Moving stream outlines out of `docs/build/outlines/`.

## Anti-goals

- A builder silently misses a rule because its outline's list left out a part.
- A planner reshapes a spec's content to suit a parser.
- A copy of the spec's text that can drift from it.
- A spec or outline reviewer that sees less than the whole spec.

## Constraints

- Scripts and tests run on macOS bash 3.2 and on Linux.
- Shared text stays harness-neutral, and the startup text doesn't change.

## Approach picked, and why

The spec becomes a folder of files: a main file and its parts. Each wave's
outline lists the parts it relies on, among its first lines. Whoever works on that
wave reads the outline, the main file and those parts. Scripts read only paths.
A path on an outline's first lines either names a file or the check fails.

A coarse split only means reading more than needed, never less. Inside a file,
any form works. Outlines point at parts and copy none of them.

| Other approach | Why not |
|---|---|
| Cut sections out by heading or id | A spec that doesn't fit the shape can't be addressed, and a renamed heading breaks every outline that names it |
| Tag each passage with the streams that need it | A wrong tag silently drops a passage, and every edit must keep the tags |
| Write the spec as structured data | Rigid, and long prose breaks easily in YAML or TOML |
| A briefing agent writes each stream's brief | It can drop or paraphrase silently, and runs again after every change |
| Agents search the spec for what they need | Each pays for the search and can miss context |
| The outline quotes what it relies on, and a script checks that each quote still matches | The runner-up: no demand on the spec, but outlines grow with copies, and any edit to a quoted passage forces a refresh |

## Design

### Today

- A spec is one file, `docs/specs/<date>-<topic>.md`.
- One session building waves writes the next wave's outline into the spec at
  Finish, and has it reviewed with `review-prep spec --doc <spec> --wave <n>`.
- A parallel plan holds the waves under `## Parallel streams`. A stream's outline
  is `docs/build/outlines/wave-<n>-<stream>.md`, whose `Spec:` line names the
  plan.
- A builder reads the spec it's given in full, and the plan too for an outline.
  `review-prep` names the outline and the plan in a code review's prompt. A lead
  resuming a build, as after a compaction, reads both again.

### The change

1. **A spec built in waves** is a main file, `docs/specs/<date>-<topic>.md`, and
   its parts, in the folder `docs/specs/<date>-<topic>/`.
   - The main file holds what every wave needs, such as the intent, the goals,
     the owner's decisions, the rules every wave follows and the shared values.
     It names each part by its path from the top of the working tree, with what
     the part holds.
   - A part holds what only some waves or streams need, such as a wave's cut,
     the outside facts, an area of the design or a shared unit. The planner
     decides the split and each part's form.
   - A parallel plan's main file keeps its `## Parallel streams` section, where
     `review-prep` and the coordinator look for it. The section holds each
     finished wave's summary, the path of the current wave's cut, and each later
     wave's sketch.
2. **Each wave's outline is a file of its own,** in `docs/build/outlines/` and
   never in the folder of parts. The wave's build takes it as its spec, and is
   named for its file, as a stream's build is today: the ledger's `# Ledger:`
   line and the builders' prompts name the outline.
   - One session's is `docs/build/outlines/<spec name>-wave-<n>.md`, so its build
     keeps today's name. It starts with the lines under "Exact values".
   - A stream's keeps its path, and its first lines add `Relies on:` after
     `Spec:`.
   - An outline is never deleted. It is its build's record, and nothing reads
     one whose build has landed.
   - `Relies on:` lists the path of each file the outline's tasks rely on, one
     to a line that starts with `- `, or reads `Relies on: none`. It may name any
     file in the working tree, such as a seam outline.
   - The outline holds the build outline that the spec contract gives, its own
     calls and the outside facts they rest on. It restates nothing of the spec.
   - A build's Start commits the spec's uncommitted files, where today it commits
     one file.
3. **Who reads what:**

   | Role | Reads |
   |---|---|
   | A planner, a coordinator, a stream's lead writing its outline, and a lead writing the next wave's outline | The main file and every part |
   | A spec, cut or outline reviewer | The main file and every part, and for a stream's outline the approved outlines of its wave |
   | A builder, a group or branch reviewer, a seam stream, and a lead starting or resuming a build from an outline | The outline, the main file, and the files on the outline's `Relies on:` list |
   | The spare, until it's given work | The main file |
   | The spare with a follow-up, and the follow-up's builder | The main file, and the parts the coordinator's message names, which the spare's prompt passes on |

4. **`review-prep`:**
   - For an outline, it reads `Relies on:` as it reads `Spec:`, before the first
     `## ` heading. The list is the run of `- ` lines right after it. It fails
     when the line is missing, when the list is empty, when a `- ` line comes
     after the list has ended, as past a blank line, and when an item names a
     file it can't read. The line itself holds nothing after `Relies on:` but
     `none`, and `none` has no items under it. A path written on the line
     fails with a message that says to list it.
   - In a group, branch or tree review whose spec is an outline, the prompt
     names the outline, the main file and each file on that list, and says to
     read only those files of the spec. With `Relies on: none`, that is the
     outline and the main file.
   - In a spec review of a main file or of an outline, and in a code review whose
     spec is a main file, such as a stream's follow-up, the prompt names the main
     file and, when it has one, its folder of parts. Whether the main file names
     each part is for the reviewers to grade, by the spec contract.
   - A spec review of a main file that isn't a parallel plan also names each
     `draft` outline that builds on it, such as the first wave's, and its scope
     says so. Approving the spec approves that outline, so it is reviewed with
     the spec, as a plan's seam outlines are with its cut.
   - An outline's `Relies on:` list is checked before anything builds from it.
     A review of an outline checks its own. A spec review of a main file checks
     the list of each outline in `docs/build/outlines/` whose `Spec:` line names
     that main file and whose status is still `draft`, such as the first wave's
     outline or a cut's seam outlines. An approved outline was checked at its own
     review, and another plan's outlines are left alone, even when the spec their
     `Spec:` line names is gone.
   - It tells the two kinds of outline apart by the main file on the `Spec:`
     line. A stream's outline builds on a parallel plan, and its review gets the
     streams contract and the approved outlines of its own wave, which its file's
     name gives. Earlier waves' outlines stay out of its scope. A review of
     one session's outline gets neither. Each review's folder is named for its
     outline, as today.
   - `--wave <n>` reviews a wave's cut in a parallel plan. It fails on an outline,
     and on a spec that isn't a parallel plan.
5. **Before the next wave's outline is written,** the spec drops what only
   landed waves used: waves whose every build has landed. A part an open build
   relies on never leaves under it.
   - In a parallel build, the coordinator does this at a pause, once every
     stream has merged, so the wave just built counts as landed.
   - In one session, the lead does it at Finish, for the waves before this one.
     This wave's build hasn't landed yet, so its parts stay until the next
     Finish.
   - A summary in the main file replaces a landed wave's cut, or sums up its
     outline. Shared units and values go once every wave or stream that used
     them has landed. An outside fact goes with the last decision in the spec
     that rests on it, so every decision that stays keeps its source. The
     owner's decisions stay, and so does anything a later wave uses. Git and the
     code hold the rest.
6. **Brevity:** in any spec or outline, a table's cell holds a phrase or a few
   sentences, never paragraphs.

## The author's calls

- Outlines live in `docs/build/outlines/`, apart from the spec's parts: an
  outline has its own owner, its own readers and its own lifetime. One session's
  is named `<spec name>-wave-<n>.md`, so every build is named for its outline's
  file, and one session's builds keep today's names.
- In one session, pruning waits a wave, so nothing an open build relies on ever
  leaves. That needs no rule about when a file may go.
- `review-prep` finds the outlines to check before a build by their `Spec:` line
  and a `draft` status, not by their names.
- The main file names each part in any form, and reviewers grade that. No
  script checks it: a part nobody indexed costs little, since whoever writes an
  outline reads every part.
- `Relies on:` may name any file, not only parts.
- A missing `Relies on:` line fails the review, so a list left out never reads
  as "everything".
- The current wave's cut is a part of its own, since only the coordinator, the
  streams' leads and its reviewers read it.
- A builder whose files don't answer a question that changes what it builds is
  blocked, as today. Nothing tells it to read further.

## The owner's decisions

- 2026-12-14: the spec in parts, with each outline naming what it relies on, for
  every spec built in waves.
- 2026-12-14: a few fixed forms that scripts check, content that reviewers
  grade, and any form inside a file.
- 2026-12-14: reviewers, not a script, check that the main file names each
  part.
- 2026-12-14: `Relies on:` is a list, one path to a line.
- 2026-12-14: outlines live in `docs/build/outlines/`, apart from the spec's
  parts, and are never deleted.
- 2026-12-11: no size limit on a spec.

## Outside facts

| Fact | Source | Checked |
|---|---|---|
| Claude Code's Read tool returns at most 25,000 tokens a call. A longer file comes back as its first page, or as an error that says how to read it, unless the session asks for it whole. Earlier versions refused such a file outright | Claude Code's Read tool description, read in a session on 2026-12-14; [tools reference](https://code.claude.com/docs/en/tools-reference); [claude-code#15687](https://github.com/anthropics/claude-code/issues/15687) for the refusal | 2026-12-14 |

The other numbers under "Intent and why" are from the owner's report of waves 3
and 4, and from `wc -c` and a count by section of the plan and its outlines on
2026-12-14. No decision rests on how the read limit behaves: the cost of every
session reading the whole spec drives the split. Only this repository's scripts
and text change.

## What is left to the builder

The wording of the text changes, `review-prep`'s internal functions, and the
layout of the tests.

## Build outline

**Size:** Medium, 10 tasks.

### Shape

- **`review-prep`,** `shared/bin/review-prep`: reads an outline's `Relies on:`
  line beside `Spec:`, tells a stream's outline from one session's, and names
  the files each kind of review reads. No new script. Tasks 2.1, 2.2 and 2.3.
- **An outline's first lines,** a data format that `review-prep`, builders,
  leads and reviewers rely on. `contracts/spec.md` owns them for one session's
  outline, and `contracts/streams.md` for a stream's. Tasks 1.2, 1.3, 1.5, 2.1
  and 2.2.
- **The main file and its parts:** `contracts/spec.md` owns the split, the
  naming of parts, and what leaves once waves have landed. `contracts/streams.md`
  adds `## Parallel streams` in the main file, the cut as a part, and pruning at
  a pause. Tasks 1.1, 1.3, 1.6 and 2.3.
- **Who reads what:** `agents/builder.md` for a builder,
  `skills/build/SKILL.md` for a lead, `templates/stream-start.md` for a stream's
  lead and the spare, `steps/parallel.md` and `templates/coordination.md` for a
  follow-up, and `review-prep` for reviewers. Tasks 1.4, 1.7 and 2.1.
- **The `review-prep` commands in the text,** which `tests/test-git-steps.sh`
  runs, as today. Tasks 1.3, 2.1 and 2.2.
- Tests make repositories in a temporary folder, as `tests/test-review-prep.sh`
  does today.

### Groups

Group 1 changes the text, and Group 2 then changes `review-prep` to match it.
Group 2 starts once Group 1 is done: both change `tests/test-git-steps.sh`,
which runs the text's commands against `review-prep`.

**Group 1: the text.**

| Task | Change | Files |
|---|---|---|
| 1.1 | The spec contract: a spec built in waves is a main file and parts, the main file names each part by its path, and the spec drops what only landed waves used: at a pause, and in one session at Finish for the waves before. An outside fact stays while a decision in the spec rests on it | `shared/contracts/spec.md` |
| 1.2 | The spec contract: one session's outline is `docs/build/outlines/<spec name>-wave-<n>.md` with its first lines, is never deleted, and holds only the build outline, its own calls and their facts. A table's cell holds a phrase or a few sentences, never paragraphs | `shared/contracts/spec.md` |
| 1.3 | The streams contract and the coordinator: the plan is a main file and parts, its `## Parallel streams` section stays in the main file and names the cut's part, a stream's outline adds `Relies on:` and restates nothing, and a pause prunes by the spec contract. The coordinator's check before starting looks for the cut's part under that heading. The throwaway plan in the Codex parallel run's guide becomes a main file with its cut in a part | `shared/contracts/streams.md`, `shared/steps/parallel.md`, `tests/test-git-steps.sh`, `tests/codex-parallel-run.md` |
| 1.4 | Who reads what, as Design 3's table gives it, for a builder, a lead, a stream's lead, a seam stream and the spare. A stream's start message points at its entry in the cut's part, not under `## Parallel streams` | `shared/agents/builder.md`, `shared/skills/build/SKILL.md`, `shared/templates/stream-start.md` |
| 1.5 | One session's waves: the build takes the wave's outline as its spec, and every build is named for its outline's file, as a stream's is today. Start commits the spec's uncommitted files. Finish reads the main file and every part, then drops what only the waves before this one used, and writes the next wave's outline in `docs/build/outlines/` | `shared/skills/build/SKILL.md` |
| 1.6 | Brainstorming writes a spec in waves as a main file and parts, with the first wave's outline in `docs/build/outlines/`, or its cut and seam outlines, and commits them | `shared/skills/brainstorm/SKILL.md` |
| 1.7 | Follow-ups: the coordinator's message to the spare names the parts the work relies on, and the spare's prompt to its builder names them too | `shared/steps/parallel.md`, `shared/templates/coordination.md` |

**Group 2: `review-prep`.**

| Task | Change | Files |
|---|---|---|
| 2.1 | An outline needs a `Relies on:` list, with its items together. A group, branch or tree review whose spec is an outline names the outline, the main file and each file on that list, and says to read only those | `shared/bin/review-prep`, `tests/test-review-prep.sh`, `tests/test-git-steps.sh` |
| 2.2 | A stream's outline is reviewed against the approved outlines of its own wave only, and one session's without the streams contract, in its own folder. `--wave` fails on an outline and on a spec that isn't a parallel plan. `steps/review.md`'s table reviews a wave's outline with `review-prep spec --doc "<outline>"` | `shared/bin/review-prep`, `shared/steps/review.md`, `tests/test-review-prep.sh`, `tests/test-git-steps.sh` |
| 2.3 | A spec review of a main file or an outline, and a code review whose spec is a main file, name the main file and its folder of parts. A spec review of a main file checks the `Relies on:` list of each `draft` outline in `docs/build/outlines/` whose `Spec:` line names it. When the main file isn't a parallel plan, the prompt names those outlines and its scope says so | `shared/bin/review-prep`, `tests/test-review-prep.sh` |

### Marked risks

None.

### Checks

| Requirement | Check | Who runs it |
|---|---|---|
| A code review of an outline names the outline, the main file and the files on `Relies on:`, says to read only those, and names no other part | `tests/test-review-prep.sh` | A test |
| A missing or empty `Relies on:` list, a gap in it, or an item that can't be read fails | `tests/test-review-prep.sh` | A test |
| One session's outline is reviewed without the streams contract, in its own folder, and a stream's against its own wave's approved outlines | `tests/test-review-prep.sh` | A test |
| `--wave` works only on a parallel plan's main file | `tests/test-review-prep.sh` | A test |
| A spec review, and a code review of a main file, name the main file and its folder. Any form inside a part passes | `tests/test-review-prep.sh` | A test |
| The `review-prep` commands in `steps/review.md` and `templates/coordination.md`, and the outline's first lines in the contracts, work | `tests/test-git-steps.sh` | A test |
| The text says what the design says: parts, outlines, who reads what, one session's waves, pruning, brevity and brainstorming | Read each file that Group 1 changes | The branch review |
| In a real build, a builder reads no part its outline doesn't name | Its transcript in the next build in waves | The owner, as a hand check |
| The spec drops what only landed waves used, an outline restates nothing, and table cells stay short | The next pause or wave's Finish, and the next spec | The owner, as a hand check |

**Finished:** every task done, the offline tests pass on macOS and Linux, and
both validators pass.

### Exact values

- Folder of parts: the main file's path without `.md`.
- A parallel plan's main file holds the heading `## Parallel streams`.
- One session's outline: `docs/build/outlines/<spec name>-wave-<n>.md`, starting
  with these lines:

  ```text
  # Outline: wave <n>
  Spec: <the main file's path>
  Relies on:
  - <path>
  - <path>
  Status: draft
  Where this outline and the spec differ, the spec governs.
  ```

- A `draft` outline: one whose `Status:` line, before its first `## ` heading,
  reads `Status: draft`.
- The list: `Relies on:` and then one `- <path>` line for each file, or the one
  line `Relies on: none`. Paths are from the top of the working tree, like
  `Spec:`.
- New `fail` lines:
  - `fail no Relies on line in <outline>`
  - `fail the Relies on list in <outline> is empty: write Relies on: none`
  - `fail the Relies on list in <outline> has a gap: keep its items together`
  - `fail the Relies on line in <outline> holds a path: list it below as - <path>`
  - `fail the Relies on line in <outline> says none, then lists items`
  - `fail --wave is for a parallel plan: review the wave's outline with --doc`

  `<outline>` is a full path, as in `review-prep`'s other `fail` lines. A file on
  `Relies on:` that can't be read fails with today's `fail cannot read <path>`.
- The scope of a review of a stream's outline: `this outline, against the spec
  it builds on and the outlines of wave <n> approved beside it`, with `<n>` from
  its file's name, `wave-<n>-<stream>.md`. A name that doesn't start with
  `wave-`, digits and `-` gets today's scope, `this outline, against the spec it
  builds on and the outlines approved beside it`.
- The scope of a review of one session's outline: `this outline, against the
  spec it builds on`.
- The scope of a spec review of a main file that isn't a parallel plan, with a
  `draft` outline that builds on it: `the whole spec, and the outline of its
  next wave`.

### Inputs most likely to break it

| Input | Test |
|---|---|
| `Relies on: none` | The prompt names the outline and the main file only |
| A path with a space, as the main file's name may have | The prompt names it whole |
| No `Relies on:` line | Fails |
| `Relies on:` with no items, and no `none` | Fails: the list is empty |
| A file on the list that can't be read | Fails, naming the file |
| `Relies on:` after the first `## ` heading | Fails as missing |
| A `- ` item after a blank line that ended the list | Fails: the list has a gap |
| `Relies on: docs/specs/foo/api.md`, one path on the line | Fails: the line holds a path, and the message says to list it |
| `Relies on: none`, then a `- <path>` line | Fails: none, then items |
| A path with `, ` in it | Named whole |
| A review of one session's outline | Its scope line names no outlines beside it, and it has no streams contract |
| A folder of parts with no files | Passes |
| A gap in the `Relies on:` list of the first wave's outline | The spec review of the main file fails, before any build |
| A one-session spec with its first wave's outline, in brainstorming | The spec review's prompt names that outline, and its scope includes it |
| A seam outline whose `Relies on:` names a missing file | The review of the cut fails |
| An earlier plan's outlines, with no `Relies on:` line, in `docs/build/outlines/` | Left alone: their `Spec:` names another plan |
| A wave 3 stream's outline review, with waves 1 and 2's outlines still there | Its scope names wave 3 only |
| A stream's outline named `api-outline.md`, with no `wave-<n>-` | Its scope is today's, naming no wave |
| An approved outline whose parts a pause has since dropped | Left alone: only `draft` outlines are checked |
| An approved outline whose body quotes `Status: draft` | Left alone: only its first lines count |
| An outline whose `Spec:` names a file that no longer exists | Left alone, with no `fail` |
| A Medium spec with no folder | Reviewed as today |
| A lead resuming after Finish's pruning, before landing | Every file its outline names is still there: Finish dropped only what earlier waves used |
| `## Parallel streams` only in a part | Reviewed as a plan that isn't parallel, as the heading's rule says |
