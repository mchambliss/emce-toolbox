# Waved specs in parts, read by scope

Status: draft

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
3. At the end of a wave, what only finished waves used leaves the spec.
4. An outline holds only what its build needs, and restates nothing of the spec.
5. These hold for every spec built in waves, by one session or in parallel.
6. Every spec and outline stays brief where it has grown most: a table's cell
   holds a phrase or a sentence, never paragraphs.

## Non-goals

- Small and Medium specs, which stay one file.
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
outline names the parts it relies on, on one header line. Whoever works on that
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
2. **Each wave's outline is a file of its own,** and the wave's build takes it as
   its spec: the ledger's `# Ledger:` line and the builders' prompts name the
   outline.
   - One session's is `<folder>/wave-<n>.md`, a part like any other, and starts
     with the lines under "Exact values". Its build keeps today's name,
     `<spec name>-wave-<n>`.
   - A stream's stays in `docs/build/outlines/`, and its first lines add
     `Relies on:` after `Spec:`.
   - `Relies on:` gives the path of each file the outline's tasks rely on,
     joined by `, `, or `none`. It may name any file in the working tree, such as
     a seam outline.
   - The outline holds the build outline that the spec contract gives, its own
     calls and the outside facts they rest on. It restates nothing of the spec.
   - A build's Start commits the spec's uncommitted files, where today it commits
     one file.
3. **Who reads what:**

   | Role | Reads |
   |---|---|
   | A planner, a coordinator, a stream's lead writing its outline, and a lead writing the next wave's outline | The main file and every part |
   | A spec, cut or outline reviewer | The main file and every part, and for a stream's outline the outlines approved beside it |
   | A builder, a group or branch reviewer, a seam stream, and a lead starting or resuming a build from an outline | The outline, the main file, and the files on the outline's `Relies on:` line |
   | The spare, until it's given work | The main file |
   | A builder given a main file, as for a follow-up | The main file, and the parts its prompt names |

4. **`review-prep`:**
   - For an outline, it reads `Relies on:` as it reads `Spec:`: before the first
     `## ` heading. It fails when the line is missing, or names a file it can't
     read.
   - The line is never wrapped. It fails when the line, less trailing spaces,
     ends in `,`, since the rest would be on a line it doesn't read. It fails on
     an empty item too, as in `a.md, , b.md`.
   - In a group, branch or tree review whose spec is an outline, the prompt
     names the outline, the main file and each file on that line, and says to
     read only those files of the spec. With `Relies on: none`, that is the
     outline and the main file.
   - In a spec review of a main file or of an outline, and in a code review whose
     spec is a main file, such as a stream's follow-up, the prompt names the main
     file and, when it has one, its folder of parts. It fails when a `.md` file
     in that folder isn't named in the main file, by its path from the top of
     the working tree or from the main file's folder, as a relative link gives
     it. A path matches as fixed text, and never right after a letter, a digit,
     `-`, `_` or `.`, so `other-topic/api.md` doesn't name `topic/api.md`.
   - An outline's `Relies on:` line is checked before anything builds from it.
     A spec review of a main file checks the line of each outline in its folder,
     such as the first wave's. A review of a parallel plan checks the line of each
     seam outline of the wave it covers: each `docs/build/outlines/wave-<n>-*.md`
     whose `Spec:` line names that plan, with `<n>` from `--wave`, or 1 without
     it. An earlier plan's outlines there are left alone.
   - It tells the two kinds of outline apart by the main file on the `Spec:`
     line. A stream's outline builds on a parallel plan, and its review gets the
     streams contract and the outlines approved beside it, as today. A review of
     one session's outline gets neither, and goes in the folder that today's
     `--wave` review of it uses.
   - `--wave <n>` reviews a wave's cut in a parallel plan. It fails on an outline,
     and on a spec that isn't a parallel plan.
5. **At the end of a wave,** before the next wave's outline is written, the spec
   drops what only finished waves used. A summary in the main file replaces the
   finished wave's cut, or sums up its outline. One session's finished outline
   stays, and the main file keeps naming it, until the next wave's build starts:
   the finished build's ledger names that file until the build has landed. A
   part that an outline still in the folder names stays until that outline goes,
   so each outline's `Relies on:` line still checks. That Start takes out the
   outline, its entry and each part kept only for it, in the commit it makes of
   the spec's files before it makes a worktree, so the next wave's branch review
   never sees them. Outside facts that only finished waves used go, and so do
   shared units and values once every wave or stream that uses them has
   finished. The owner's decisions stay, and so does anything a later
   wave uses. Git and the code hold the rest. In a parallel build the
   coordinator does this at a pause. In one session, the lead does it at Finish.
6. **Brevity:** in any spec or outline, a table's cell holds a phrase or a
   sentence, never paragraphs.

## The author's calls

- One session's outline lives in the folder as `wave-<n>.md`, and its build
  keeps today's name, `<spec name>-wave-<n>`.
- The main file names its parts in any form. The check is only that each part's
  path appears in it. A path there that names no file isn't caught, but an
  outline's `Relies on:` path is.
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
- 2026-12-11: no size limit on a spec.

## Outside facts

| Fact | Source | Checked |
|---|---|---|
| Claude Code's Read tool refuses a file over 25,000 tokens, and asks for it in parts. The desktop app's limit is 10,000 | [claude-code#15687](https://github.com/anthropics/claude-code/issues/15687), [claude-code#40357](https://github.com/anthropics/claude-code/issues/40357) | 2026-12-14 |

The other numbers under "Intent and why" are from the owner's report of waves 3
and 4, and from `wc -c` and a count by section of the plan and its outlines on
2026-12-14. Only this repository's scripts and text change.

## What is left to the builder

The wording of the text changes, `review-prep`'s internal functions, and the
layout of the tests.

## Build outline

**Size:** Medium, 9 tasks.

### Shape

- **`review-prep`,** `shared/bin/review-prep`: reads an outline's `Relies on:`
  line beside `Spec:`, tells a stream's outline from one session's, names the
  files each kind of review reads, and checks the folder of parts. No new
  script. Tasks 2.1, 2.2 and 2.3.
- **An outline's first lines,** a data format that `review-prep`, builders,
  leads and reviewers rely on. `contracts/spec.md` owns them for one session's
  outline, and `contracts/streams.md` for a stream's. Tasks 1.2, 1.3, 1.5, 2.1
  and 2.2.
- **The main file and its parts:** `contracts/spec.md` owns the split, the
  naming of parts, and what leaves at the end of a wave. `contracts/streams.md`
  adds `## Parallel streams` in the main file, the cut as a part, and pruning at
  a pause. Tasks 1.1, 1.3, 1.6 and 2.3.
- **Who reads what:** `agents/builder.md` for a builder,
  `skills/build/SKILL.md` for a lead, `templates/stream-start.md` for a stream's
  lead and the spare, and `review-prep` for reviewers. Tasks 1.4 and 2.1.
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
| 1.1 | The spec contract: a spec built in waves is a main file and parts, the main file names each part by its path, and the end of a wave drops what only finished waves used, keeping each part an outline still in the folder names | `shared/contracts/spec.md` |
| 1.2 | The spec contract: one session's outline is `<folder>/wave-<n>.md` with its first lines, and holds only the build outline, its own calls and their facts. A table's cell holds a phrase or a sentence | `shared/contracts/spec.md` |
| 1.3 | The streams contract and the coordinator: the plan is a main file and parts, its `## Parallel streams` section stays in the main file and names the cut's part, a stream's outline adds `Relies on:` and restates nothing, and a pause prunes by the spec contract. The coordinator's check before starting looks for the cut's part under that heading | `shared/contracts/streams.md`, `shared/steps/parallel.md`, `tests/test-git-steps.sh` |
| 1.4 | Who reads what: a builder, and a lead starting or resuming from an outline, read it and the files on its `Spec:` and `Relies on:` lines. A stream's lead reads the whole spec to write its outline. A seam stream's start message names its approved outline, so it reads as a builder does, and the spare reads the main file until it's given work. A builder given a main file, as for a follow-up, reads it and the parts its prompt names | `shared/agents/builder.md`, `shared/skills/build/SKILL.md`, `shared/templates/stream-start.md` |
| 1.5 | One session's waves: the build takes the wave's outline as its spec. The skill's opening lines give its `<name>` as the main file's name, from the outline's `Spec:` line, plus `-wave-<n>`. Start, before it makes the worktree, takes out the finished wave's outline, its entry and each part kept only for it, and commits the spec's files, and Finish prunes, keeping its own outline, and writes the next wave's outline as its own file | `shared/skills/build/SKILL.md` |
| 1.6 | Brainstorming writes a spec in waves as a main file and parts, with the first wave's outline or cut, and commits the spec's files | `shared/skills/brainstorm/SKILL.md` |

**Group 2: `review-prep`.**

| Task | Change | Files |
|---|---|---|
| 2.1 | An outline needs a `Relies on:` line, on one line. A group, branch or tree review whose spec is an outline names the outline, the main file and each file on that line, and says to read only those | `shared/bin/review-prep`, `tests/test-review-prep.sh`, `tests/test-git-steps.sh` |
| 2.2 | A stream's outline is reviewed as today, and one session's without the streams contract, in its own folder. `--wave` fails on an outline and on a spec that isn't a parallel plan. `steps/review.md`'s table reviews a wave's outline with `review-prep spec --doc "<outline>"` | `shared/bin/review-prep`, `shared/steps/review.md`, `tests/test-review-prep.sh`, `tests/test-git-steps.sh` |
| 2.3 | A spec review of a main file or an outline, and a code review whose spec is a main file, name the main file and its folder of parts, and fail on a part the main file doesn't name. A spec review of a main file checks the `Relies on:` line of each outline in its folder, and of a parallel plan's outlines for the wave it covers whose `Spec:` line names that plan | `shared/bin/review-prep`, `tests/test-review-prep.sh` |

### Marked risks

None.

### Checks

| Requirement | Check | Who runs it |
|---|---|---|
| A code review of an outline names the outline, the main file and the files on `Relies on:`, says to read only those, and names no other part | `tests/test-review-prep.sh` | A test |
| A missing, empty, wrapped or unreadable `Relies on:` fails | `tests/test-review-prep.sh` | A test |
| One session's outline is reviewed without the streams contract, in its own folder, and a stream's as today | `tests/test-review-prep.sh` | A test |
| `--wave` works only on a parallel plan's main file | `tests/test-review-prep.sh` | A test |
| A spec review, and a code review of a main file, name the main file and its folder, and catch a part the main file doesn't name. Any form inside a part passes | `tests/test-review-prep.sh` | A test |
| The `review-prep` commands in `steps/review.md` and `templates/coordination.md`, and the outline's first lines in the contracts, work | `tests/test-git-steps.sh` | A test |
| The text says what the design says: parts, outlines, who reads what, one session's waves, pruning, brevity and brainstorming | Read each file that Group 1 changes | The branch review |
| In a real build, a builder reads no part its outline doesn't name | Its transcript in the next build in waves | The owner, as a hand check |
| The end of a wave drops what only finished waves used, an outline restates nothing, and table cells stay short | The next pause or wave's Finish, and the next spec | The owner, as a hand check |

**Finished:** every task done, the offline tests pass on macOS and Linux, and
both validators pass.

### Exact values

- Folder of parts: the main file's path without `.md`.
- A parallel plan's main file holds the heading `## Parallel streams`.
- One session's outline: `<folder>/wave-<n>.md`, starting with these lines:

  ```text
  # Outline: wave <n>
  Spec: <the main file's path>
  Relies on: <path>, <path>
  Status: draft
  Where this outline and the spec differ, the spec governs.
  ```

- The folder of a review of one session's outline:
  `.toolbox/<spec name>-wave-<n>/spec/`.
- The line: `Relies on: <path>, <path>`, or `Relies on: none`. Paths are from the
  top of the working tree, like `Spec:`.
- New `fail` lines:
  - `fail no Relies on line in <outline>`
  - `fail the Relies on line in <outline> ends in a comma: keep it on one line`
  - `fail the Relies on line in <outline> has an empty item`
- The scope of a review of one session's outline: `this outline, against the
  spec it builds on`.

  `<outline>` and `<main file>` are full paths, as in `review-prep`'s other
  `fail` lines. `<part>` is from the top of the working tree. A file on
  `Relies on:` that can't be read fails with today's `fail cannot read <path>`.
  - `fail <part> is not named in <main file>`
  - `fail --wave is for a parallel plan: review the wave's outline with --doc`

### Inputs most likely to break it

| Input | Test |
|---|---|
| `Relies on: none` | The prompt names the outline and the main file only |
| A path with a space, as the main file's name may have | The prompt names it whole |
| A part in a folder inside the folder of parts | It must be named too |
| A part named in a table, or by a link relative to the main file | Passes |
| No `Relies on:` line | Fails |
| `Relies on:` with nothing after it | Fails as missing |
| A file on `Relies on:` that can't be read | Fails, naming the file |
| `Relies on:` after the first `## ` heading | Fails as missing |
| A `Relies on:` line wrapped after a comma | Fails, naming the line |
| `Relies on: a.md, ` with a trailing space | Fails as wrapped |
| `Relies on: a.md, , b.md` | Fails on the empty item |
| The main file names `other-topic/api.md`, and the folder holds `topic/api.md` | Fails: the part isn't named |
| A review of one session's outline | Its scope line names no outlines beside it, and it has no streams contract |
| A folder of parts with no files | Passes |
| A wrapped `Relies on:` line in the first wave's outline | The spec review of the main file fails, before any build |
| A seam outline whose `Relies on:` names a missing file | The review of the cut fails |
| An earlier plan's `wave-1-*.md` outlines, with no `Relies on:` line, in `docs/build/outlines/` | The new plan's review passes: their `Spec:` names another plan |
| A Medium spec with no folder | Reviewed as today |
| A lead resuming after Finish's pruning, before landing | Its outline is still there, and named in the main file |
| `## Parallel streams` only in a part | Reviewed as a plan that isn't parallel, as the heading's rule says |
