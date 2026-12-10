# One standard for every agent in a build

Status: approved 2026-12-09

## Intent and why

Leads, builders and reviewers in a build work to different expectations. In
real builds, a view filtered rows by a label string and worked out state that
the shared model owns. A tuning spec approved that, and two branch reviews
passed it. Tests pinned design values, asserted on framework type names and
slept on the wall clock, and one timer was guarded by a flag, a token and task
cancellation at once. All of it was found at the end of the branch or after the
merge.

At 0.1.9 the plugin's text causes this:

- Outline, spec review and branch review check rules against "the layer the
  project's architecture gives it", which points at nothing.
- A lead decides every question with no limit. A shortcut it takes is built,
  and reaches the owner as a `spec-mandated` `Open:` line after the code exists.
- A builder's model follows risk marks alone, so design work runs on Sonnet.
- During a build only a task with a marked risk is reviewed. Everything else
  waits for the branch review, so later groups copy an earlier group's pattern.
- In a Small build the lead writes the code, on its own model, and never reads
  the builder's reuse rule.
- The branch review checks rules that builders are never given: test-only
  hooks, shared test helpers, several flags guarding one transition.

## Goals

1. One standard of good design and good tests, held in one file, reaches every
   agent that plans, writes or judges code, word for word.
2. The architecture lives in the code and the spec. A spec builds on the code's
   units, and improves them where the work warrants. A spec for a new project
   lays out the initial architecture.
3. No ruling, review grade or spec reading trades the standard for less work.
   Only the owner can, in the spec.
4. Every group is reviewed against the standard before its `done` lines. The
   branch is reviewed again at the end. A build with one group has only the
   branch review, which covers the same commits.
5. One rule for handling a group's or a branch's findings.
6. A builder never runs above Opus at `high`, and runs on Sonnet only for
   routine work.
7. The lead decides by the standard, and stops for the owner only when it is
   truly stuck.
8. A spec is as short as the work allows, with no fixed length.

## Non-goals

- The Antigravity plugin. It adopts this later.
- Architecture documents. The code and the specs hold the architecture.
- Changes to the fast lane, diagnose, foundations, `templates/stream-start.md`
  and landing. The standard and the build skill already reach them. `rules.md`
  only loses "at its size", since the build skill no longer changes with size.
  The closing report only takes its risks from "the reviews'", not "the branch
  review's", since group reviews name risks too.
- Outside reviewers for each group.
- CI for this repository. It has none, and the offline tests run by hand on
  macOS and Linux. Setting one up is work of its own.

## Anti-goals

- Two wordings of one rule, so that two readers disagree.
- A standard that makes reviews churn on taste: style findings, or a split
  nobody needs.
- Specs that grow by ceremony rather than by what the build needs.
- A lead that stops for the owner on a question the standard answers.

## Constraints

- The writing rules in `AGENTS.md`.
- `rules.md` and `habits.md` together hold at most 5,500 characters. The owner
  approved this budget on 2026-12-09.
- Scripts run on macOS bash 3.2 and on Linux, and the offline tests pass on
  both.
- Tests pin interface text, not prose.
- The release is 0.2.0.
- No session ids, log positions or evidence sources in the plugin's text or its
  commits.

## Approaches

| | Approach | Cost |
|---|---|---|
| A | One standard in `habits.md`. Startup text and the builder hook deliver it as they already do. `review-prep` copies it into every review prompt | 760 more characters of startup text |
| B | A separate file, delivered by the builder hook, `review-prep`, and a pointer in the build skill | The fast lane and diagnose go without it. The test rules stay in `habits.md`, so reviewers need two sources |
| C | The same words in each file that needs them, kept in step by a test | The most text, and every edit touches several files |

Picked: A. It has one source and uses the delivery paths that exist. The owner
approved its budget.

## Design

### The standard

The standard is the section `## The standard` in `habits.md`: "A good test" and
"Keep the design". The heading shows in the startup text, in a builder's
context and in every review prompt, so every file calls it "the standard". A
shortcut is a break of the standard.

`habits.md` becomes, word for word:

```text
## Testing and checking

**Test first.** Write the test first for new behavior and bug fixes, and
watch it fail: a test you never saw fail may prove nothing. Skip this
for spikes, configuration, generated code, docs and pure styling. Run
those and look at the result. If a test is only practical after the
code, break the code once to see the test fail.

**Check before you claim.** Say something works only after you ran the
check that proves it, on the code as it stands now, and read the output.
A passing run still counts while nothing has changed. An agent's report
isn't proof: look at its diff.

**Check outside facts live.** Your training data is months old. Before a
claim carries weight in a decision, search the web for it, or check the
installed source or the thing itself. This covers versions, APIs,
platform capabilities, limits, prices, and any "that isn't possible".
Say where you checked. If you can't verify a claim, say so. Check
agents' reports the same way.

## The standard

**A good test:**

- names the fault it catches, and that fault is a bug, not a decision
  someone might change on purpose;
- checks what the code does, not how it is written;
- has an expected value worked out by hand, never by the code under test;
- uses the real thing, and fakes only what is slow or outside the project;
- never checks the fake itself;
- controls time with an injected clock, or waits for a condition, never
  a fixed sleep;
- needs no test-only hook in production code;
- uses the shared test helpers, not a copy;
- is the cheapest one that proves the requirement.

**Keep the design.** The code is the architecture. Keep to it and to the
spec's plan.

- Give each unit one job and a clear interface, so it can be read and
  tested alone.
- Put each rule and piece of state in the one unit that owns it, not
  behind several flags.
- Keep files small enough to read at once. Split one you're changing
  only when it has grown unwieldy.
- Match the code's patterns and layout. Where it has none, group code by
  what changes together, not by technical layer.
- Reuse before you write. Share code that two places need now. Build
  nothing for a need you don't have.

The standard is part of every spec. Only the owner's decision, recorded in
the spec, waives it.
```

The closing line covers both lists. It means that a spec can't leave out work
the standard needs, and that neither a ruling nor a shortcut the spec asks for
excuses a break, unless the spec records the owner's decision. No other file
restates it. With "at its size" gone from `rules.md`, `rules.md` and
`habits.md` come to 5,496 characters.

| Reader | Gets the standard from |
|---|---|
| The lead, stream leads, the coordinator, the fast lane, diagnose, the spec writer | Startup text, as now |
| Builders | The builder-start hook, as now |
| The reviewer agent, for spec, group and branch reviews | `review-prep`, which copies it into the prompt |
| Gemini, for spec and branch reviews | `review-prep`, the same way |

### `review-prep`

Both templates gain `@STANDARD@`, where a section would go. `review-prep` fills
it with the lines of the plugin's own `habits.md`, from the line
`## The standard` up to the next line that starts with `## `, or the end of the
file. When that heading is missing, it prints
`fail cannot find the standard in <path>`, exits 1 and writes nothing.

A new kind writes a group review's prompt from `branch-review.md`:

```text
review-prep group --ledger <ledger> --group <n> [--tip <commit>]
```

`<base>` is the commit on the ledger's first line `Group <n>: from <commit>`.

| Part | Value |
|---|---|
| Commits | `<base>..<tip>`, both as full hashes. `<tip>` is `HEAD` when not given |
| Spec | From the ledger, as for a branch |
| Part built here | `group <n>` |
| Ledger | The ledger's full path |
| Prompt | `<ledger's folder>/review-group-<n>.md` |
| Output | `prompt=<path>`, then `range=<base>..<tip>` |

It fails, with one `fail` line, when:

- `--ledger` or `--group` is missing, or `<n>` isn't a whole number. These
  print the usage line, which gains the new kind;
- the ledger has no `Group <n>: from` line: `fail no Group <n> line in <ledger>`;
- `<base>` or `<tip>` isn't a commit;
- `<base>` isn't an ancestor of `<tip>`, or is the same commit;
- the working tree has uncommitted work, as for a branch with a ledger.

The `spec` and `branch` kinds don't change, apart from `@STANDARD@`.

### The branch template, used for groups and branches

- **Before the diff:** read the spec, and the code that the change touches and
  builds on. The code is the architecture.
- The `spec-mandated` paragraph goes. The standard's closing line, in the
  copied section, sets the spec's limit.
- "Don't report a problem that a ruling already names" gains "unless it breaks
  the standard", so a ruling never hides a break.
- `@STANDARD@` follows "Before the diff", with one line saying that the
  builders worked to it.
- **Grades:** `must-fix` blocks a merge, and every break of the standard is
  `must-fix`. `should-fix` is as now.
- **What to check, in this order:**
  1. Correctness, as now, and an error swallowed where nothing handles it.
  2. The spec, as now.
  3. Interfaces that disagree between tasks.
  4. Each marked risk the spec lists for the part built here.
  5. Each break of the standard in code the range adds or changes, and code in
     the range that repeats code outside it.
  6. Missing checks, as now.
- The Maintainability and Weak checks items go: the standard holds them.
- **Not findings:** an unlikely case with little cost, a style preference, a
  borderline call on the standard, and anything the spec rules out. A clear
  break of the standard stays `must-fix`.

### The spec template

- `@STANDARD@` follows the scope, with one line saying that builders will work
  to it and reviewers will judge the code by it.
- **Grades:** `critical` also covers a plan that breaks the standard without
  the owner's recorded decision, anywhere in the spec, as in `steps/review.md`.
- **The design** gains:
  - the existing bullet "For more than 5 tasks it also has goals, non-goals…"
    also asks for how the relevant code is divided today and how the work
    changes it, building on the code's own units, or for a new project the
    initial architecture. One bullet, not two that start the same way;
  - independent subsystems get specs of their own.
- **The build outline:** these replace the checks for shared pieces, layers and
  large files:
  - the shape lets the code keep the standard: each unit the work adds or
    extracts has a responsibility, an interface and one home; each data format
    that two tasks share is named; each new rule has the unit that owns it; and
    each unwieldy file a task changes has a split;
  - it extracts code the work touches that is copied or tangled, where the work
    warrants it, and adds nothing for a need the work doesn't have.
- "The outline is about a page" becomes: no text the build doesn't need, such
  as a function's body, the steps to write one, or a repeat of the code or of
  another section.

### The brainstorm skill

The steps keep their numbers, so "just dive in" still runs steps 1, 3 and 6.

| Where | Change |
|---|---|
| 1. Read first | Read until you can explain how the relevant parts work today and what the change touches |
| 2. Ask | Ask openly until intent, goals, non-goals, anti-goals and constraints are clear, and give no how before then. Ask about platform, language, library and structure only when the owner wants to make those calls. If the request is several independent projects, name them, agree on an order, and spec one at a time: each delivers working, testable software on its own |
| 4. Approaches | Weigh several, and drop any that fight the why or the constraints. Build on what the project already uses, and record each default you choose as your call. Offer the best two or three, with trade-offs and your pick, in a message of their own, before you write the spec |
| 7. Spikes | Run one when a quick, throwaway prototype is the cheapest way to test feasibility or settle a direction |
| 9. Hand over | Also list each shortcut the spec records as the owner's decision |
| The form of a spec | Write the shortest spec the work needs to meet its requirements. "About half a page" and "about a page" go |
| The full form | The design says how the relevant code is divided today, and how the work changes it. On a new project, it lays out the initial architecture for the product. The units themselves, with their interfaces, are in the outline's shape, which both forms have |

The outline's shape becomes:

- each unit the work adds or extracts, with its responsibility, its interface,
  its home and the tasks that use it. The first group builds the shared ones;
- each data format that two tasks share, such as a file or a message, with its
  home and the tasks that use it;
- each new rule, and the unit that owns it;
- each file a task changes that has grown unwieldy, and how it splits;
- the code the work touches that is copied or tangled, and the extraction that
  fixes it, where the work warrants one;
- how tests control time, input and outside services, and where that lives;
- a plan that breaks the standard is a shortcut. Ask the owner, and record the
  decision in the spec.

The outline still gives no function's body, and no steps to write one.

### The build skill

**The ledger** gains one line, `Group <group>: from <commit>`, with the full
hash of `HEAD` just before the group's first commit. The ledger section gives
its form. Build says when to write it: one line per group, when you start a
builder that commits, or before you commit a group's files yourself.

**Start,** resuming: a group with a `Group` line and no `done` or `set aside`
lines is open. Once its builder has reported, review it.

**Build,** at every size:

- Give each group, in order, to its own `emce-toolbox:builder` agent. The lead
  writes no code.
- **The model:** pass `model: sonnet` and `effort: medium` for a routine,
  well-specified group: existing patterns, styling, straightforward wiring,
  renames, configuration, docs and routine test additions. Pass neither for any
  other group, such as one with a marked risk, complex logic or debugging, or
  one that designs or builds an interface or a shared unit. Neither gives Opus
  at `high`. Never pass more.
- The prompt: as now.
- **Groups that run at the same time:** as now. Commit each group's files by
  itself, one group after another, and review each group once all of them are
  committed. Commit their fixes yourself too, by path. Add their `done` lines
  only after every one of their reviews is over.
- **After each report:**
  1. Look at the diff and the commits to confirm the report.
  2. Run `review-prep group --ledger "<ledger>" --group <n>`. When later
     commits are already on the branch, add `--tip` with the group's last
     commit.
  3. Start one `emce-toolbox:reviewer` with `Read <prompt> and follow it.`, and
     pass no model or effort.
  4. Read `${CLAUDE_PLUGIN_ROOT}/steps/review.md`. Grade and fix the findings by
     the "Group or branch" column of its findings table, and check the risks as
     it says. Then, here in the build skill:
     - resume the group's builder for the fixes when every fix is routine, or
       when it ran on Opus. Otherwise give them to a new builder, passing
       neither model nor effort;
     - when another round runs, resume the reviewer with the fixes' commits. If
       it is gone, start a fresh one with a new prompt from the command that
       made the first one.
  5. Then add the `done` lines.

  A build with one group skips steps 2 to 4: the branch review covers the same
  commits.
- The size split, the separate review of a task with a marked risk, and the
  lead's own check for repeated code all go.

**Don't wait for the owner:**

- A question: decide it by the standard, the sound way, even when that costs
  more, and add a `Ruling:` line. When the sound way needs files outside the
  group, the ruling widens the group. A tangle in code the work doesn't change
  is an `Idea:` line, so a ruling never grows into a refactor nobody asked for.
- A spec that asks for a shortcut it doesn't record as the owner's decision:
  rule for the sound way.
- Extra work or a better approach: as now.
- The list of reasons to stop doesn't change.

**Finish,** step 2: give a fix to a builder, with the model rule from Build.
Have the fix reviewed by one `emce-toolbox:reviewer`, with the prompt from the
command below. Handle its findings as in step 4. Then run the full check again.

```text
review-prep branch --ledger "<ledger>" --base <commit before the fix> --part "a fix for what the full check found"
```

This prompt replaces the branch review's, whose review is over by then.

### The review steps

The findings table's "Branch" column becomes "Group or branch". It is the one
home of these rules for both:

| Row | Spec or outline | Group or branch |
|---|---|---|
| Grades | `critical`: it would have built the wrong thing, or it plans a break of the standard that the spec doesn't record as the owner's decision. Otherwise `minor` | `must-fix`: it blocks a merge, as does every break of the standard. Otherwise `should-fix` |
| Fix | As now | Every `must-fix`, and each `should-fix` that someone using the software would meet |
| Asks for more than the spec, or another approach | As now | An `Idea:` line |
| Another round | As now | Only after you fix a `must-fix`. Three rounds at most |
| Who reviews again | As now | Whoever raised a `must-fix` you fixed |

The other rows stay as they are, and the `spec-mandated` row goes.

**The fix pass:**

- On a spec, or outside a build: do it yourself.
- On a branch in a build: give the list to one builder, with `model: sonnet`
  and `effort: medium` only when every fix is routine, and otherwise neither.

Who fixes a group's findings, and how its reviewer looks again, live in the
build skill, where they're used. "A later round" stays as it is: it is for
specs and branches, and needs no word about groups.

"Check each risk a branch review names" becomes "Check each risk a group or
branch review names". The rest of that rule doesn't change.

### The agents

- `builder.md`: its helper line goes, since the standard holds it. A new line:
  a spec that breaks the standard without recording the owner's decision leaves
  the builder `blocked`.
- `reviewer.md`: the description reads "Reviews a spec, a group of tasks or a
  branch". "On a branch or a task" becomes "On a group or a branch".

### Parallel builds

Streams run the build skill, so they get group reviews and the model rule from
it. These change in `templates/coordination.md`, for streams:

- **The opening line,** "This file speaks for the owner", gains: it never
  records a shortcut as the owner's decision unless the owner made it.
- **The table of what streams do differently** doesn't change. "Questions" and
  "Files" already send a fix that needs other streams' files, or anything about
  the spec, to the coordinator.
- **Rebasing** onto `main` happens only between groups: no builder or reviewer
  running, and every committed group with its `done` lines. This replaces "only
  while no builder is running". A rebase changes the hashes in `done` lines,
  and no open group then has a `Group` line older than the rebase.
- **Tests:** "your reviewer" becomes "your reviewers", so every group review's
  prompt carries the stream's copies and locks.
- **A follow-up** is no longer a fast lane change. Give it to a builder, and
  have it reviewed by one `emce-toolbox:reviewer`, with the prompt from the
  command below. Handle its findings as for a group. The next wave's outline is
  as now.

  ```text
  review-prep branch --base <commit before the follow-up> --spec "<spec>" --part "<the follow-up>"
  ```

These change in `steps/parallel.md`, for the coordinator:

- **Cut the wave into streams:** a shared unit from the outline's shape is
  built by one stream and merged early, as a shared interface is now.
- **While streams work:** answer questions by the standard, the sound way. A
  shortcut is among what only the owner can decide, and goes into the
  checkpoint.
- **At a pause:** a fix for what the full check on `main` finds is a follow-up.

### The compaction scenario

`run_compaction` in `tests/scenarios.sh` builds part of the sample spec with
the Agent tool turned off, which the new build skill can't do.

- The sample spec's outline puts `truncate` in group 1 and `count_words` in
  group 2, as tasks 1.1 and 2.1.
- Sessions 1 and 3 may use the Agent tool and `SendMessage`, which resumes a
  builder or a reviewer. Other scenarios keep `SendMessage` off. Session 1 asks
  for group 1 only.
- `judge_compaction` still looks for `Task 1.1: done`.
- If a run shows that a builder and a reviewer don't fit in the 900-second
  session limit, the limit rises for that scenario.

### The rest

- `tests/test-hooks.sh`: the budget becomes 5,500.
- `tests/test-names.sh`: `spec-mandated` leaves the allowed labels.
- `tests/test-git-steps.sh`: the commands in the build skill run as the ones in
  `steps/review.md` do.
- `README.md`: a build is reviewed group by group and again at the end, and
  `habits.md` holds the testing habits and the standard.
- `.claude-plugin/plugin.json`: 0.2.0.

## The owner's decisions

All on 2026-12-09.

- Claude Code only, for now.
- Startup budget of 5,500 characters.
- No architecture documents. The code is the architecture, and a spec states
  what it adds or changes, or lays out a new project's architecture.
- The architecture principles: one responsibility per unit with a clear
  interface; understood and tested alone; files that fit in context; split by
  responsibility, not technical layer; independent subsystems in separate
  specs; follow existing patterns, with targeted splits only; YAGNI and DRY
  without premature abstraction. How a spec arrives at them follows the
  brainstorm changes above.
- The lead grades review findings by the standard, and reviews no code. It
  stops for the owner only when truly stuck.
- A builder never runs above Opus at `high`. The lead may run on Opus at
  `xhigh` or on Fable.
- Small builds use builders too.
- Every group gets its own review, and the branch a separate one. A build with
  one group has only the branch review.
- A break of the standard is `must-fix`.
- A spec's shortcut with no recorded owner's decision: the lead rules for the
  sound way.
- The fast lane and diagnose keep building in the owner's session.
- The swallowed-errors rule stays in the reviewer's correctness check, not in
  the standard.
- A spec is the shortest the work needs. No fixed lengths.
- Parallel builds keep the same rules:
  - a stream rebases only between groups, with no builder or reviewer running;
  - a widened group stays inside what the stream owns. A fix that needs other
    files, or a ruling against the spec, goes to the coordinator first;
  - a stream puts its own copies and locks in every reviewer's prompt;
  - a follow-up goes to a builder and is reviewed, not built as a fast lane
    change;
  - the coordinator decides by the standard, and records a shortcut as the
    owner's decision only on the owner's word;
  - a shared unit is built by one stream and merged early.

## My own calls

- The wording of the standard, within the owner's principles. "Match the code's
  patterns and layout. Where it has none, group code by what changes together"
  settles the pull between two of them: existing layout wins, and new layout
  groups by responsibility.
- `habits.md` gains the heading `## The standard`, its three checking habits
  come first, and its last line no longer uses "standard" in another sense.
- `review-prep group`, its arguments and its prompt's name.
- The ledger line `Group <n>: from <commit>`. `review-prep group` reads its
  base from it, and the resume rule finds an open group by it. Since streams
  rebase only between groups, an open group's commit is always on the branch.
- A fix after the full check, and a follow-up in a parallel wave, are reviewed
  through the branch kind, with their own base and part.
- The branch template examines each marked risk in its part, and looks for code
  that repeats code outside the range.
- `steps/review.md` holds the handling of group findings, so the build skill
  points to its column, not to a copy.
- A borderline call on the standard isn't a finding, so `must-fix` keeps its
  teeth for clear breaks without churning on taste.
- Groups that ran at the same time get their `done` lines only after all their
  reviews, and the lead commits their fixes by path.
- The outline's shape names each data format two tasks share.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| With no `model` or `effort`, the Agent tool runs a plugin's agent on its definition's model and effort, not the parent session's | [Sub-agents](https://code.claude.com/docs/en/sub-agents), on the order of model sources and on the `effort` field; `tests/scenarios.sh --scenario agents` checks it live | 2026-12-09 |
| `CLAUDE_CODE_EFFORT_LEVEL` outranks an agent's `effort` and a per-call effort. `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` makes Claude Code ignore an agent's `model`. Either can lift a builder past Opus at `high`, and plugin text can't prevent it | [Sub-agents](https://code.claude.com/docs/en/sub-agents) | 2026-12-09 |
| A model or effort passed when an agent starts stays in effect when it is resumed | [Sub-agents](https://code.claude.com/docs/en/sub-agents) | 2026-12-09 |
| `SendMessage` takes no model or effort, so a resumed builder can't move to a stronger model | The `SendMessage` tool's parameters in Claude Code: `to`, `message`, `summary`, `notify_when_idle` | 2026-12-09 |
| A per-call `effort` needs Claude Code 2.1.292 or later. `README.md` asks for 2.1.339, and 2.1.340 is installed | [Sub-agents](https://code.claude.com/docs/en/sub-agents); `claude --version` | 2026-12-09 |
| A hook's `additionalContext` is capped at 10,000 characters. The startup text stays well inside it | [Hooks](https://code.claude.com/docs/en/hooks), read through a summary, not word for word | 2026-12-09 |

## Left to the builder

- The wording of all text except the exact values below, by `AGENTS.md`.
- How `review-prep` finds the standard and checks its arguments, within the
  interface above.
- Test names.

## Build outline

**Size:** Medium, 12 tasks, one wave.

### Shape

- **The standard,** in `habits.md`. Every later task names it, and
  `review-prep` copies it. Task 1.1 writes it.
- **`@STANDARD@` and `review-prep group`,** in `bin/review-prep`, with the
  interface above. The templates use the first, and the build skill the second.
  Tasks 1.2 and 1.3 build them.
- **Where each rule lives:**

  | Rule | Home |
  |---|---|
  | What the standard is | `habits.md` |
  | How a reviewer judges a group or a branch | `templates/branch-review.md` |
  | How the lead handles any review's findings, and who fixes | `steps/review.md` |
  | When and how a group is reviewed | `skills/build/SKILL.md` |
  | What routine work is, and a builder's model | `skills/build/SKILL.md` |
  | That the standard is part of every spec, and only the owner's recorded decision waives it | The standard's closing line, in `habits.md` |

- **Large files:** none. `bin/review-prep` grows by about 40 lines.
- **Tests:** temporary repositories, as `tests/test-review-prep.sh` makes now.
  The test of a missing heading runs a copy of the script and the templates,
  beside a `habits.md` without one.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `habits.md` as above, and the budget test at 5,500 | `habits.md`, `tests/test-hooks.sh` |
| 1.2 | `review-prep` fills `@STANDARD@`. Both templates gain it | `bin/review-prep`, `templates/branch-review.md`, `templates/spec-review.md`, `tests/test-review-prep.sh` |
| 1.3 | `review-prep group` | `bin/review-prep`, `tests/test-review-prep.sh` |
| 2.1 | The branch template, as designed | `templates/branch-review.md` |
| 2.2 | The spec template, as designed | `templates/spec-review.md` |
| 3.1 | The build skill, and the test that runs its commands | `skills/build/SKILL.md`, `tests/test-git-steps.sh` |
| 3.2 | The review steps | `steps/review.md` |
| 3.3 | The builder and reviewer agents | `agents/builder.md`, `agents/reviewer.md` |
| 3.4 | The brainstorm skill | `skills/brainstorm/SKILL.md` |
| 3.5 | The parallel docs, and the test that runs the follow-up command | `steps/parallel.md`, `templates/coordination.md`, `tests/test-git-steps.sh` |
| 4.1 | The compaction scenario | `tests/scenarios.sh`, and `tests/test-scenarios.sh` if its pinned text changes |
| 4.2 | `README.md`, `tests/test-names.sh`, version 0.2.0, and the sweep | `README.md`, `tests/test-names.sh`, `.claude-plugin/plugin.json` |

Group 1 is code and tests. Groups 2 and 3 need its interface. Group 3's tasks
share the routine list, the findings table and the review
commands, so one builder writes them. Group 4 comes last, since the sweep checks everything.

### Marked risks

None.

### Exact values

- `habits.md`, above.
- Budget: 5,500. Version: `0.2.0`.
- The `review-prep` interface: the kind `group`; `--ledger`, `--group`,
  `--tip`; `review-group-<n>.md`; `group <n>`; the heading `## The standard`;
  `fail cannot find the standard in <path>`; `fail no Group <n> line in <ledger>`.
- The ledger line `Group <group>: from <commit>`.
- The standard's closing line, in `habits.md` only: "The standard is part of
  every spec. Only the owner's decision, recorded in the spec, waives it."
- The fix rule, in `steps/review.md` only: "Every `must-fix`, and each
  `should-fix` that someone using the software would meet".
- The routine list, in `skills/build/SKILL.md` only: "existing patterns,
  styling, straightforward wiring, renames, configuration, docs and routine
  test additions".
- The name "the standard", for the section in `habits.md`, in every file that
  refers to it.

### Checks

| Requirement | Check |
|---|---|
| The standard reaches every reader, word for word | Tests: the spec, branch and group prompts each hold `## The standard`. A test with a stand-in `habits.md` shows where the copied section starts and stops. The builder hook's test exists |
| The budget | `test_startup_text_budget` at 5,500 |
| `review-prep group` | Tests for its output, the prompt's Commits, Spec, Part and Ledger lines, the base from the first `Group <n>` line, a `--tip` before `HEAD`, and each failure |
| A missing heading fails cleanly | Test: one `fail` line, exit 1, no prompt written |
| The commands in the build skill and the parallel docs work | `tests/test-git-steps.sh` runs them |
| The compaction scenario fits the new build skill | `tests/scenarios.sh --scenario compaction`, run once by this build |
| Prose agrees across files | The sweep below, in task 4.2 |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep.** Run over `rules.md`, `habits.md`, `agents`, `skills`, `steps`
and `templates`, with each file's lines joined first, as `nm_paths` in
`tests/test-names.sh` does. Each search must give the result shown:

| Search | Result |
|---|---|
| `spec-mandated` | Nothing |
| `layer`, any case | Only "not by technical layer", in `habits.md` |
| `about a page`, `half a page` | Nothing |
| `risky task` | Nothing |
| `Small` in `skills/build/SKILL.md` | Nothing |
| `in your habits` | Nothing |
| `fast lane` in `templates/coordination.md` | Nothing |
| `no builder is running` | Nothing |
| `excuses a break` | Nothing |
| `part of every spec` | `habits.md` only |
| The fix rule, exact | `steps/review.md` only |
| The routine list, exact | `skills/build/SKILL.md` only |
| `the standard` | `habits.md`, and each file that refers to it |

The summary lists every file that states each expectation, and confirms that
they agree.

**Finished** means every task is committed, the checks above pass, and the
version is 0.2.0.

**Hand checks, for the owner:** the rest of `tests/scenarios.sh`, and the shape
trial in `docs/trials/2026-12-09-shape` run against 0.2.0. Its scoring key
still credits an outline of about a page.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A later edit to `habits.md` renames `## The standard` | Missing heading: one `fail` line, nothing written |
| A heading added after the standard | The prompt stops at it |
| No `Group <n>` line in the ledger | `fail no Group <n> line in <ledger>` |
| A stray second `Group <n>` line | The first one counts, so the range doesn't shrink |
| A `Group` line from before a rebase | Not an ancestor: `fail` |
| A builder that made no commits, so the base is the tip | Same commit: `fail` |
| `--group 2/x` or `--group ""` | Usage `fail` |
| A concurrent group's uncommitted files | Uncommitted work: `fail` |
| Two groups committed one after the other | `--tip` keeps the second group's commits out of the first group's range |
| `review-prep group` run from a subfolder, with a relative spec path in the ledger | The prompt's Spec line holds the full path |
