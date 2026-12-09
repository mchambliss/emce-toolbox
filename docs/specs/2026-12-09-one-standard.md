# One standard for every agent in a build

Status: draft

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
3. No ruling trades the standard for less work. Only the owner can, in the
   spec.
4. Every group is reviewed against the standard before its `done` lines. The
   branch is reviewed again at the end.
5. Group and branch reviews share one fix rule and one rule for another round.
6. A builder never runs above Opus at `high`, and runs on Sonnet only for
   routine work.
7. The lead decides by the standard, and stops for the owner only when it is
   truly stuck.
8. A spec is as short as the work allows, with no fixed length.

## Non-goals

- The Antigravity plugin. It adopts this later.
- Architecture documents. The code and the specs hold the architecture.
- Changes to `rules.md`, the fast lane, diagnose, foundations, the parallel
  docs, the closing report and landing. The standard and the build skill
  already reach them.
- Outside reviewers for each group.
- New ledger lines.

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
| A | One standard in `habits.md`. Startup text and the builder hook deliver it as they already do. `review-prep` copies it into every review prompt | 766 more characters of startup text |
| B | A separate file, delivered by the builder hook, `review-prep`, and a pointer in the build skill | The fast lane and diagnose go without it. The test rules stay in `habits.md`, so reviewers need two sources |
| C | The same words in each file that needs them, kept in step by a test | The most text, and every edit touches several files |

Picked: A. It has one source and uses the delivery paths that exist. The owner
approved its budget.

## Design

### The standard

The standard is "A good test" and "Keep the design", in `habits.md`. A shortcut
is a break of the standard.

`habits.md` gains this, word for word. Two bullets in "A good test", before
"is the cheapest one that proves the requirement":

```text
- needs no test-only hook in production code;
- uses the shared test helpers, not a copy;
```

And this block, between "A good test" and "Check before you claim":

```text
**Keep the design.** The code is the architecture. Keep to it and to the
spec's plan for it.

- Give each unit one job and a clear interface, so it can be read and
  tested alone.
- Put each rule and each piece of state in the one unit that owns it, not
  behind several flags.
- Keep files small enough to read at once. Group code by what changes
  together, not by technical layer.
- Match the code's patterns. Split a file you're changing only when it has
  grown unwieldy.
- Reuse before you write. Share code that two places need now. Build
  nothing for a need that may never come.
- Never trade these, or a good test, for less work. Only the owner can,
  in the spec.
```

That brings `rules.md` and `habits.md` to 5,492 characters.

| Reader | Gets the standard from |
|---|---|
| The lead, stream leads, the coordinator, the fast lane, diagnose, the spec writer | Startup text, as now |
| Builders | The builder-start hook, as now |
| The reviewer agent and Gemini, for spec, group and branch reviews | `review-prep`, which copies it into the prompt |

Where a skill, steps file or agent names the standard, it names both blocks:
`"A good test" and "Keep the design", in your habits`. The two review templates
hold it in a section called `The standard`.

### `review-prep`

Both templates gain `@STANDARD@`. `review-prep` fills it with the lines of
the plugin's own `habits.md`, from the line that starts
`**A good test:**` up to the line that starts `**Check before you claim.**`,
which it leaves out. When either line is missing, it prints
`fail cannot find the standard in <path>`, exits 1 and writes nothing.

A new kind writes a group review's prompt from `branch-review.md`:

```text
review-prep group --ledger <ledger> --group <n> --base <commit> [--tip <commit>]
```

| Part | Value |
|---|---|
| Commits | `<base>..<tip>`, both as full hashes. `<tip>` is `HEAD` when not given |
| Spec | From the ledger, as for a branch |
| Part built here | `group <n>` |
| Ledger | The ledger's full path |
| Prompt | `<ledger's folder>/review-group-<n>.md` |
| Output | `prompt=<path>`, then `range=<base>..<tip>` |

It fails, with one `fail` line, when:

- `--ledger`, `--group` or `--base` is missing, or `<n>` isn't a whole number.
  These print the usage line, which gains the new kind;
- `<base>` or `<tip>` isn't a commit;
- `<base>` isn't an ancestor of `<tip>`, or is the same commit;
- the working tree has uncommitted work, as for a branch with a ledger.

The `spec` and `branch` kinds don't change, apart from `@STANDARD@`.

### The branch template, used for groups and branches

- **Before the diff:** read the spec, and the code that the change touches and
  builds on. The code is the architecture.
- The `spec-mandated` paragraph becomes: a ruling never excuses a break of the
  standard; the spec excuses one only where it records it as the owner's
  decision.
- A new section, `The standard`, holds `@STANDARD@`. It says that the builders
  worked to this standard.
- **Grades:** `must-fix` blocks a merge, and every break of the standard is
  `must-fix`. `should-fix` is as now.
- **What to check, in this order:**
  1. Correctness, as now, and an error swallowed where nothing handles it.
  2. The spec, as now.
  3. Interfaces that disagree between tasks.
  4. Each marked risk the spec lists for the part built here.
  5. Each break of the standard, and code in the range that repeats code
     outside it.
  6. Missing checks, as now.
- The Maintainability and Weak checks items go: the standard holds them.
- **Not findings:** as now, without the `spec-mandated` exception.

### The spec template

- A new section, `The standard`, holds `@STANDARD@`. It says that builders will
  work to it and reviewers will judge the code by it.
- **The design** gains:
  - it says how the relevant code is divided today, and which units the work
    adds, changes or extracts, building on the code's own. A spec for a new
    project lays out the initial architecture;
  - independent subsystems get specs of their own.
- **The build outline:** these replace the checks for shared pieces, layers and
  large files:
  - the shape lets the code keep the standard: each shared unit has one home,
    each new rule the unit that owns it, and each unwieldy file a task changes
    a split;
  - it extracts code the work touches that is copied or tangled, where the work
    warrants it, and adds nothing for a need the work doesn't have;
  - a plan that breaks the standard is `critical` unless the spec records it as
    the owner's decision.
- "The outline is about a page" becomes: no text the build doesn't need, such
  as a function's body, the steps to write one, or a repeat of the code or of
  another section.

### The brainstorm skill

| Where | Change |
|---|---|
| 1. Read first | Read until you can explain how the relevant parts work today and what the change touches |
| 2. Ask | Ask openly until intent, goals, non-goals, anti-goals and constraints are clear, and give no how before then. Notice whether the owner wants to make the platform, language, library and structure calls, or leaves the how to you. Build on what the project already uses. State each default you choose, and record it as your call |
| A new step after 2 | If the request is several independent projects, name them, agree on an order, and spec one at a time. Each delivers working, testable software on its own |
| 4. Approaches | Weigh several, and drop any that fight the why or the constraints. Offer the best two or three, with trade-offs and your pick, in a message of their own, before you write the spec |
| 7. Spikes | Run one when a quick, throwaway prototype is the cheapest way to test feasibility or settle a direction |
| 9. Hand over | Also list each shortcut the spec records as the owner's decision |
| The form of a spec | Write the shortest spec the work needs to meet its requirements. "About half a page" and "about a page" go |
| The full form | The design says how the relevant code is divided today, and which units the work adds, changes or extracts, interface first. On a new project, it lays out the initial architecture for the product |

The outline's shape becomes:

- each unit the work adds or extracts, with its responsibility, its interface,
  its home and the tasks that use it. The first group builds the shared ones;
- each new rule, and the unit that owns it;
- each file a task changes that has grown unwieldy, and how it splits;
- the code the work touches that is copied or tangled, and the extraction that
  fixes it, where the work warrants one;
- how tests control time, input and outside services, and where that lives;
- a plan that breaks the standard is a shortcut. Ask the owner, and record the
  decision in the spec.

The outline still gives no function's body, and no steps to write one.

### The build skill

**Build,** at every size:

- Give each group, in order, to its own `emce-toolbox:builder` agent. The lead
  writes no code.
- **The model:** pass `model: sonnet` and `effort: medium` for a routine,
  well-specified group. Pass neither for any other group, such as one with a
  marked risk, complex logic or debugging, or one that designs or builds an
  interface or a shared piece. Neither gives Opus at `high`. Never pass more.
- The prompt, and groups that run at the same time: as now. Groups that run at
  the same time are reviewed once all of them are committed.
- **After each report:**
  1. Look at the diff and the commits to confirm the report.
  2. Run `review-prep group`, with `--base` set to the commit before the
     group's first.
  3. Start one `emce-toolbox:reviewer` with `Read <prompt> and follow it.`, and
     pass no model or effort.
  4. Grade each finding yourself, against the spec and the standard.
  5. Fix by the fix rule. Resume the group's builder when every fix is routine,
     or when it ran on Opus. Otherwise give the fixes to a new builder, passing
     neither.
  6. Another round comes only after you fix a `must-fix`: resume the reviewer
     with the fix's commits. Three rounds at most. A finding not fixed gets a
     `Ruling:` line, and one still open after the last round an `Open:` line.
  7. Then add the `done` lines.
- The size split, the separate review of a task with a marked risk, and the
  lead's own check for repeated code all go.

**Don't wait for the owner:**

- A question: decide it by the standard, the sound way, even when that costs
  more, and add a `Ruling:` line. When the sound way needs files outside the
  group, the ruling widens the group.
- A spec that asks for a shortcut it doesn't record as the owner's decision:
  rule for the sound way.
- The list of reasons to stop doesn't change.

**Finish,** step 2: give a fix to a builder, run the full check again, and have
the fix reviewed as a group is.

### The review steps

- **Grades, Branch:** `must-fix` blocks a merge, as does every break of the
  standard.
- **Fix, Branch:** the fix rule.
- The `spec-mandated` row goes.
- **The fix pass:** on a spec, or outside a build, do it yourself. In a build,
  give the list to one builder, with `model: sonnet` and `effort: medium` only
  when every fix is routine, and otherwise neither.

### The agents

- `builder.md`: its helper line goes, since the standard holds it. A new line:
  a spec that asks for a break of the standard, without recording it as the
  owner's decision, leaves the builder `blocked`.
- `reviewer.md`: the description reads "Reviews a spec, a group of tasks or a
  branch". "On a branch or a task" becomes "On a group or a branch".

### The rest

- `tests/test-hooks.sh`: the budget becomes 5,500.
- `tests/test-names.sh`: `spec-mandated` leaves the allowed labels.
- `README.md`: a build is reviewed group by group and again at the end, and
  `habits.md` holds the testing and design habits.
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
  brainstorm steps above.
- The lead grades review findings by the standard, and reviews no code. It
  stops for the owner only when truly stuck.
- A builder never runs above Opus at `high`. The lead may run on Opus at
  `xhigh` or on Fable.
- Small builds use builders too.
- Every group gets its own review, and the branch a separate one.
- A break of the standard is `must-fix`.
- A spec's shortcut with no recorded owner's decision: the lead rules for the
  sound way.
- The fast lane and diagnose keep building in the owner's session.
- The swallowed-errors rule stays in the reviewer's correctness check, not in
  the standard.
- A spec is the shortest the work needs. No fixed lengths.

## My own calls

- The wording of the standard, within the owner's principles.
- `review-prep group`, its arguments and its prompt's name.
- The two bold lines in `habits.md` mark the standard's ends for the script.
- No ledger line for group reviews: a group's `done` lines come only after its
  review.
- Fixes after the final full check are reviewed as a group is.
- The branch template examines each marked risk in its part, and looks for code
  that repeats code outside the range.
- Each file that names the standard spells out both blocks, in the same words.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| With no `model` or `effort`, the Agent tool runs a plugin's agent on its own definition's model and effort, not the parent session's | The Agent tool's parameter descriptions in Claude Code; `tests/scenarios.sh --scenario agents` checks it live | 2026-12-09 |
| `SendMessage` takes no model or effort, so a resumed builder can't move to a stronger model | The `SendMessage` tool's parameters in Claude Code | 2026-12-09 |
| Whether a builder dispatched on Sonnet stays on Sonnet when resumed | `unverified`. Nothing depends on it: fixes that aren't routine go to a new builder | |

## Left to the builder

- The wording of all text except the exact values below, by `AGENTS.md`.
- How `review-prep` finds the standard and checks its arguments, within the
  interface above.
- Test names.

## Build outline

**Size:** Medium, 10 tasks, one wave.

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
  | How the lead handles a group review | `skills/build/SKILL.md` |
  | How the lead handles a branch review | `steps/review.md` |
  | A builder's model | `skills/build/SKILL.md` |
  | The fix pass's model | `steps/review.md` |

- **Large files:** none. `bin/review-prep` grows by about 40 lines.
- **Tests:** temporary repositories, as `tests/test-review-prep.sh` makes now.
  The test of a missing marker runs a copy of the script and the templates,
  beside a `habits.md` without one.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | The standard in `habits.md`, and the budget test at 5,500 | `habits.md`, `tests/test-hooks.sh` |
| 1.2 | `review-prep` fills `@STANDARD@`. Both templates gain the section that holds it | `bin/review-prep`, `templates/branch-review.md`, `templates/spec-review.md`, `tests/test-review-prep.sh` |
| 1.3 | `review-prep group` | `bin/review-prep`, `tests/test-review-prep.sh` |
| 2.1 | The branch template, as designed | `templates/branch-review.md` |
| 2.2 | The spec template, as designed | `templates/spec-review.md` |
| 3.1 | The build skill | `skills/build/SKILL.md` |
| 3.2 | The review steps | `steps/review.md` |
| 3.3 | The builder and reviewer agents | `agents/builder.md`, `agents/reviewer.md` |
| 3.4 | The brainstorm skill | `skills/brainstorm/SKILL.md` |
| 4.1 | `README.md`, `tests/test-names.sh`, version 0.2.0, and the sweep | `README.md`, `tests/test-names.sh`, `.claude-plugin/plugin.json` |

Group 1 is code and tests. Groups 2 and 3 need its interface. Group 3's tasks
share the fix rule, the routine list and the shortcut rule, so one builder
writes them. Group 4 is routine.

### Marked risks

None.

### Exact values

- The standard's text, above.
- Budget: 5,500. Version: `0.2.0`.
- The `review-prep` interface: the kind `group`; `--ledger`, `--group`,
  `--base`, `--tip`; `review-group-<n>.md`; `group <n>`;
  `fail cannot find the standard in <path>`.
- The fix rule, in these words, in `skills/build/SKILL.md` and
  `steps/review.md`: "Fix every `must-fix`, and each `should-fix` that someone
  using the software would meet."
- The routine list, in these words, in the same two files: "existing patterns,
  styling, straightforward wiring, renames, configuration, docs and routine
  test additions".
- The name of the standard, wherever a skill, steps file or agent uses it:
  `"A good test" and "Keep the design", in your habits`.

### Checks

| Requirement | Check |
|---|---|
| The standard reaches every reader, word for word | Tests: the spec, branch and group prompts each hold `**A good test:**`, `- needs no test-only hook in production code;` and `**Keep the design.**`, and not `**Check before you claim.**`. The builder hook's test exists |
| The budget | `test_startup_text_budget` at 5,500 |
| `review-prep group` | Tests for its output, the prompt's Commits, Spec, Part and Ledger lines, and each failure |
| A missing marker fails cleanly | Test: one `fail` line, exit 1, no prompt written |
| Prose agrees across files | The sweep below, in task 4.1 |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep.** Run over `rules.md`, `habits.md`, `agents`, `skills`, `steps`
and `templates`. Each must give the result shown:

| Search | Result |
|---|---|
| `spec-mandated` | Nothing |
| `layer`, any case | Only "not by technical layer", in `habits.md` |
| `about a page`, `half a page` | Nothing |
| `risky task` | Nothing |
| `Small` in `skills/build/SKILL.md` | Nothing |
| The fix rule, exact | Both files named above |
| The routine list, exact | Both files named above |
| `Keep the design` | `habits.md`, and each file that names the standard |

The summary lists every file that states each expectation, and confirms that
they agree.

**Finished** means every task is committed, the checks above pass, and the
version is 0.2.0.

**Hand checks, for the owner:** `tests/scenarios.sh`, and the shape trial in
`docs/trials/2026-12-09-shape` run against 0.2.0. Its scoring key still credits
an outline of about a page.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A later edit to `habits.md` moves a marker line | Missing marker: one `fail` line, nothing written |
| `--base` on another branch | Not an ancestor: `fail` |
| A builder that made no commits, so `--base` is the tip | Same commit: `fail` |
| `--group 2/x` or `--group ""` | Usage `fail` |
| A concurrent group's uncommitted files | Uncommitted work: `fail` |
| `review-prep group` run from a subfolder, with a relative spec path in the ledger | The prompt's Spec line holds the full path |
