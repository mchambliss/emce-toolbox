# Layers: one source for every shared expectation

Status: approved 2026-12-10

## Intent and why

Roles in the plugin work to expectations that are copied by hand from file to
file, and the copies drift:

- The spec writer is told to give exact values, the files each group touches
  and what is left to the builder. The spec reviewer checks none of them.
- The code reviewer grades a missing test by whether the spec gave that check to
  an agent run or a person. The spec writer is never told it can. The code
  reviewer also grades swallowed errors and silent inputs by rules no builder
  gets.
- Grades are defined in three files, the sandbox paragraph in both review
  templates, and the plain-shell rule in three files.
- The Antigravity plugin says the same things in other words. Its `rules.md`
  matches this one's only 73% word for word.

The standard already works the right way: one file, delivered to every role by a
hook or by `review-prep`. This work gives every shared expectation that
treatment, and divides the plugin into layers that a second harness can adopt.
The next step brings the Antigravity plugin into one repository with this one.

A recent build also found gaps in today's text, listed in
`docs/2026-12-10-build-wave-feedback-edits.md`. Wave 1 fixes them first, so that
wave 2's build runs on the fixed text.

## Goals

1. Each expectation that more than one role shares lives in one file. It
   reaches every role that writes, checks or relies on it, by delivery, never by
   a copy.
2. A reviewer judges only against a contract, or the spec being built, and
   whoever writes that output receives the same contract. A review template
   says only how to check: what to read, in what order, what evidence to give,
   and how to report. A rule that lives only in a role's own file is never
   graded.
3. The harness-neutral files are listed, and a test holds them to naming nothing
   of one harness but Claude Code's native forms for paths and skill names.
   Harness mechanics stay in harness files.
4. `AGENTS.md` states the architecture as the rule for every later change.
5. The first three gaps above are closed.
6. Wave 1 closes the gaps the recent build found, and ships as 0.2.3 before
   wave 2 starts. Wave 2 ships as 0.3.0.

## Non-goals

- The Antigravity plugin and its repository. The shared repository is the next
  step, and so is how it installs two plugins.
- Neutral harness procedures. The build skill, landing, parallel sessions, Codex,
  running reviews, coordination, stream start, the agents, the hooks and the
  scripts keep their mechanics.
- Splitting the agents' own instructions into neutral and harness parts. Moving a
  builder's instructions from its agent file into added context changes how it
  reads them, and needs live checks of its own.
- New expectations beyond the gap fixes. Text moves, and changes voice where a
  contract describes an output, but keeps its meaning.
- Grading commit size. It stays the builder's own rule.

## For the shared repository

The next project needs these, and this one leaves room for them:

- Each harness gets a plugin folder of its own, so that Antigravity keeps its
  native `rules/` startup and no harness loads another's files.
- A script with tests copies the neutral files into Antigravity's folder. It maps
  `${CLAUDE_PLUGIN_ROOT}/`, `@ROOT@/` and `emce-toolbox:` to Antigravity's forms,
  and adds the frontmatter its rules files need.
- Before it maps skill names, check whether Antigravity follows
  `emce-toolbox:<name>` as written.
- Check whether Antigravity's rule includes can point at shared files instead of
  copies.
- Antigravity has no hook when an agent starts, and its rules files reach every
  agent. It reaches the readers in the delivery table its own way.
- The ledger's `Rules:` line, which only parallel streams write, stays with
  parallel sessions.

## Anti-goals

- A neutral file that only one harness can follow.
- A role judged by a contract that never reaches it.
- More text in every session or agent than the moved rules and the gap fixes
  need.
- A copy of a contract left behind in a procedure.

## Constraints

- `AGENTS.md`: every word costs context; tests pin interface text, not prose;
  scripts run on macOS bash 3.2 and on Linux; commands are dry-run before they go
  into the text.
- The startup budget rises only on the owner's word.
- Claude Code caps a hook's output at 10,000 characters.
- Claude Code fills in `${CLAUDE_PLUGIN_ROOT}` in skill, command and agent text,
  not in a file one of them reads. Steps files name their neighbors by "this
  file's folder".
- Gemini and Codex reviewers get only the prompt file.

## Approaches

| | Approach | Verdict |
|---|---|---|
| A | Keep the layout. Add a rule and a table of writer–reviewer pairs to `AGENTS.md` | Rejected: careful hand-syncing is what produced the gaps |
| B | Contracts and shared rules in files of their own, delivered at run time by hooks, `review-prep` and reads | Picked by the owner. It is how the standard already works |
| C | Copy shared text into the shipped files before each release, with a test that they are current | Rejected: two copies of each text in the repository, easy to edit the wrong one, and text needed only sometimes loads every time |
| — | Skills pull in contracts with `!` command lines | Dropped: a deny rule that matches the command stops the skill loading, and `disableSkillShellExecution` or Cowork loads it without the contract |
| — | Shared text uses only forms both harnesses read: paths from the file's folder and bare skill names | Declined by the owner: Claude Code would lose its filled-in plugin path and exact skill names. The shared repository maps Claude's forms instead |

## Design

### Today

Text is divided by role. Startup text is `rules.md` and `habits.md`. Each skill,
steps file, agent and template holds its own copy of whatever else it needs. Only
the standard is shared by delivery: `hooks/session-start` and
`hooks/builder-start` print `habits.md`, and `review-prep` copies its
`## The standard` section into review prompts.

### Wave 1: tuning today's text

Wave 1 applies the seven edits in `docs/2026-12-10-build-wave-feedback-edits.md`
to today's files, with two changes, so that the writer and the checker share each
rule:

- **Edit 1:** the Grades row stays as it is. The standard gains "No change
  weakens or drops a check." after its list of what a good test is. Every break
  of the standard is already `must-fix`, and builders and every session get the
  standard.
- **Edit 5:** the rule of a unit for the whole of each copy also goes into the
  brainstorm skill's outline shape, beside the spec template's copy.

Wave 2 then moves each tuned rule to its home:

- the whole-copy rule to `contracts/spec.md`;
- the check rule to `contracts/standard.md`;
- the new kinds of judgment work to `rules.md`;
- the round and commit rules to `steps/findings.md`.

Since edit 7 takes the sentence on risks out of the sandbox paragraph,
`harness/sandbox.md` doesn't carry it.

### Layers

| Layer | Holds | Home |
|---|---|---|
| Contracts | What each output must be | `contracts/` |
| Shared rules | How the owner's session works, and how any agent works | `rules.md`, `habits.md` |
| Harness rules | What only Claude Code needs, in sessions and agents | `harness/` |
| Procedures | The steps one role follows | `skills/`, `steps/`, `agents/`, `templates/` |

`shared-files.txt` lists the harness-neutral files: `rules.md`, `habits.md`,
`contracts/`, `skills/brainstorm/SKILL.md`, `skills/diagnose/SKILL.md`,
`skills/foundations/SKILL.md`, `steps/closing-report.md`, `steps/findings.md`,
`templates/branch-review.md` and `templates/spec-review.md`.

A neutral file names actions and kinds of work, never a tool, model, setting or
product of one harness. It names the plugin's own files only as
`${CLAUDE_PLUGIN_ROOT}/<path>`, `@ROOT@/<path>` or a path from its own folder,
and its skills and agents as `emce-toolbox:<name>`. Those are Claude Code's
native forms, and the only ones of one harness allowed. The shared repository
maps them for Antigravity. Neutral rules, habits and contracts are plain
Markdown, with no frontmatter or harness markers.

### Contracts

Each describes the output, not the role that writes it, as the standard does.

| File | Holds | From |
|---|---|---|
| `contracts/standard.md` | The standard, with two rules added | `habits.md`, `## The standard`; the added rules from item 1 of the branch template |
| `contracts/spec.md` | Sizes and the form each takes, waves, status lines, what a marked risk is, and the form of a spec and its outline | The brainstorm skill's Sizes table less its review column, Waves, and The form of a spec, with the gap fixes below |
| `contracts/findings.md` | The grades for a spec or outline and for a group or branch, how a missing check is graded, and what isn't a finding | The spec template's Grades, Not findings and its rule on facts; the branch template's Grades, Missing checks and its paragraph of non-findings; the Grades row of `steps/review.md` |
| `contracts/ledger.md` | The ledger's path, its lines and what each means | The build skill's "The ledger" |

The standard gains the two rules the branch template grades by and no builder
gets: where the spec is silent about an input, do what a reasonable user would
expect, and never swallow an error that nothing handles.

These move into `contracts/spec.md` from the spec template's checks, so that the
writer gets them:

- every requirement reaches a task, and every task traces to a requirement;
- every requirement has one reading, a builder never has to guess where a wrong
  guess would change the result, and no two sections contradict each other;
- each requirement's check says who runs it: a test, an agent run, or a person,
  as a hand check;
- a task is marked for a risk of data loss, a security hole or a concurrency
  bug, and for no other;
- no placeholders;
- each choice about an interface, a dependency, a data format or a migration is a
  stated decision;
- independent subsystems get specs of their own;
- the outside facts table holds every fact a decision rests on, such as versions,
  APIs, platform capabilities and limits.

From the brainstorm skill, `contracts/spec.md` keeps only what the output must
hold: when the project has no quick way to run one test, or no CI that runs the
same commands, the first group sets that up, or the spec says why not.

`contracts/ledger.md` writes the review line as one entry per reviewer that ran,
naming no reviewer. `steps/review.md` names them as now, so a ledger reads the
same. No script reads that line.

### Harness rules

| File | Holds | Reaches | From |
|---|---|---|---|
| `harness/rules.md` | The model and effort for routine work, lookups and judgment work | Sessions | `rules.md`, Subagents, and the models in the build skill and `steps/review.md` |
| `harness/shell.md` | Plain shell commands | Sessions, the builder and the reviewer | The shell rule in both agents and the build skill |
| `harness/sandbox.md` | What an outside reviewer's sandbox allows | Review prompts | Both templates' sandbox paragraphs, joined |

What routine and judgment work are is neutral. It moves from the build skill to
`rules.md`, with the rule to judge it from the work, not from a label in a spec.
Lookups count as routine. `harness/rules.md` gives routine work and lookups
`model: sonnet` and `effort: medium`, and judgment work Opus at `high`, with
neither passed to the plugin's own agents, which carry it. It keeps "never Haiku
or Fable" and "never a stronger model or effort". Neutral text names the kind of
work, never a model or a setting.

### Procedures

| Change | Files |
|---|---|
| Brainstorm reads `contracts/spec.md` before it sizes or writes a spec, after "just dive in" too. It keeps its steps, the review column as its rule for step 8, its handover list, and its instruction to load `emce-toolbox:foundations` while it writes when the project lacks a quick test command or CI that runs the same commands | `skills/brainstorm/SKILL.md` |
| A later wave's outline is written in the form `contracts/spec.md` gives | The build skill's Finish step 3, and At a pause step 2 in `steps/parallel.md` |
| Findings handling leaves running reviews. `steps/findings.md` holds the findings table less its Grades row, the fix pass and the risks. `steps/review.md` runs reviewers and points to it, and so does the build skill's step 4 | `steps/findings.md`, `steps/review.md`, `skills/build/SKILL.md` |
| A fix list goes to a builder as routine work only when every fix is routine, and as judgment work otherwise. It names no model or setting | `steps/findings.md` |
| The build skill reads `contracts/ledger.md` at Start, before step 1. Its model paragraph dispatches a routine group as routine work and any other as judgment work, as `harness/rules.md` says, and names no model itself. It loses its shell rule and keeps "Add ledger lines with the Edit tool" | `skills/build/SKILL.md` |
| The spec template fills in the standard, the form, the grades and the sandbox. Its own text says how to check: read the spec and the code it builds on, check its facts, keep to the wave's scope, and report | `templates/spec-review.md` |
| The branch template fills in the grades and the sandbox. The order of its checks stays. Item 1 judges correctness by the spec and the standard, and states no rule of its own | `templates/branch-review.md` |
| The builder and reviewer agents lose the shell rule | `agents/builder.md`, `agents/reviewer.md` |

Roles that rely on the ledger keep naming its lines, as they do now.

### Delivery

| Text | Reaches | Through |
|---|---|---|
| `rules.md`, `harness/rules.md`, `harness/shell.md`, `habits.md`, `contracts/standard.md` | Every session, in that order | `hooks/session-start` |
| `habits.md`, `contracts/standard.md`, `harness/shell.md` | The builder | `hooks/agent-start` |
| `harness/shell.md` | The reviewer agent | `hooks/agent-start` |
| `contracts/standard.md`, `contracts/findings.md`, `harness/sandbox.md` | Every review prompt | `review-prep`: `@STANDARD@`, `@GRADES@`, `@SANDBOX@` |
| `contracts/spec.md` | Spec and outline review prompts | `review-prep`: `@SPECFORM@` |
| `contracts/spec.md` | Whoever writes a spec or an outline | A read from brainstorm, build and parallel sessions |
| `contracts/findings.md` | Whoever handles findings | A read from `steps/findings.md` |
| `contracts/ledger.md` | The build session | A read from the build skill |

Who gets each text holds for every harness. The last column is how Claude Code
gets it there. Another harness reaches the same readers its own way.

`review-prep` reads each file whole. A file it can't read is
`fail cannot read <path>`, and nothing is written. `hooks/agent-start` takes the
files to print as arguments, prints those it can read, and prints nothing when it
can read none.

### `AGENTS.md`

A section `## Architecture`, before "Writing the plugin's text", says that every
change follows it, and holds:

- the layers table;
- that `shared-files.txt` lists the neutral files, what a neutral file may name,
  and that neutral rules, habits and contracts stay plain Markdown;
- three principles:
  - native forms stay native: shared text uses only the fixed list of Claude
    Code's forms, which a tested script will map for the other harness, and is
    never flattened to a form neither harness prefers;
  - push before pull: shared text reaches a role by a hook or a fill where it
    can, and by a read only when a task starts, never partway through;
  - name actions, not tools: neutral text names actions and kinds of work, and
    harness rules map them to tools and settings;
- one source: a rule that more than one role shares lives in its layer, and
  reaches roles by a hook, a fill or a read, never a copy;
- that who gets each contract holds for every harness, while how it gets there
  belongs to the harness;
- a reviewer judges only against a contract or the spec being built, and whoever
  writes that output receives the contract; a review template says only how to
  check; a rule only in a role's own file is never graded; a role that relies on
  part of an output names it as the contract does;
- where delivery lives: `hooks/session-start`, `hooks/hooks.json`,
  `review-prep`'s fills, and the reads in procedures;
- for a new or changed rule: put it in its layer first; for a contract, check
  that every role that writes, checks or relies on it still gets it; a new term
  of one harness joins the neutrality test's list;
- why: both harnesses will share the neutral layers from one repository.

"Writing the plugin's text" changes to fit: text goes where it is used, except
what several roles share, and the budget covers the startup text.

## The owner's decisions

- 2026-12-10: approach B.
- 2026-12-10: the Antigravity plugin is out of scope. The next step brings it
  into one repository with this plugin. Harness mechanics stay in harness files.
- 2026-12-10: `AGENTS.md` states the architecture as the rule for every change.
- 2026-12-10: version 0.3.0.
- 2026-12-10: neutral files keep Claude Code's native forms for paths and skill
  names, and the shared repository maps them for Antigravity. Flattening them to
  forms both harnesses read was declined.
- 2026-12-10: `AGENTS.md` adds three principles: native forms stay native, push
  before pull, and name actions, not tools.
- 2026-12-10: the startup budget rises from 5,500 to 6,600 characters, in wave
  1.
- 2026-12-10: a tuning wave goes first, from the feedback edits, with the changes
  to edits 1 and 5.

## My own calls

- The folders are `contracts/` and `harness/`. The standard keeps its name, in
  `contracts/standard.md`.
- The ledger is a contract: scripts, reviewers, the closing report and landing
  rely on its lines.
- Findings handling leaves `steps/review.md`, so that both harnesses can share
  it.
- Rules a reviewer grades by move into contracts the writer gets: the spec
  checks into `contracts/spec.md`, and the two correctness rules into the
  standard.
- What routine and judgment work are goes in `rules.md`, in the startup text:
  only the owner's session routes work, and the build skill and findings handling
  both use it. That, the shell rule and the two correctness rules are why the
  budget rises.
- Models live only in `harness/rules.md`, for sessions alone. The plain-shell
  rule lives only in `harness/shell.md`, which sessions and both agents get. The
  reviewer getting it at start is new; it still gets no habits.
- Fill names are one word, as `review-prep`'s pattern requires.
- `shared-files.txt` is the one list of neutral files. The test reads it, and so
  will the shared repository.
- The neutrality test checks a list of words from both harnesses, grouped by
  harness. It leaves out common words, such as effort, model, inherit and
  workspace. It misses rewording, so reviews still check the rule.
- `AGENTS.md` says where delivery lives, not a copy of it.
- Claude's wording is the source. Settling the Antigravity plugin's drifted
  wording waits for the shared repository.

## Outside facts

| Fact | Source | Checked |
|---|---|---|
| Claude Code fills in `${CLAUDE_PLUGIN_ROOT}` in a plugin's skill, command and agent text, and in hook commands. It isn't in the environment of commands the agent runs | https://code.claude.com/docs/en/plugins-reference.md, "Where each variable resolves" | 2026-12-10 |
| A hook's `additionalContext` and plain output are capped at 10,000 characters. Over that, the agent gets a file path and a preview of 2,000 characters | https://code.claude.com/docs/en/hooks.md, output limits | 2026-12-10 |
| A `SubagentStart` hook can add context, matched on the agent's type, such as `^emce-toolbox:builder$` | hooks.md, and today's builder hook: `test_builder_gets_the_habits` and `tests/scenarios.sh --scenario agents` | 2026-12-10 |
| A skill's `!` command line that a deny rule matches stops the skill loading. `disableSkillShellExecution` replaces each line with a placeholder, and so does Cowork | https://code.claude.com/docs/en/skills.md, "Inject dynamic context" and "How Claude Code handles the body of a synced skill" | 2026-12-10 |
| Installed Claude Code | `claude --version`: 2.1.341 | 2026-12-10 |
| Antigravity's rules files carry `trigger: always_on` frontmatter, and it names the plugin's folder `<plugin-root>` | `/Users/me/Development/emce-toolbox-agy/rules/habits.md` and `steps/review.md` | 2026-12-10 |
| Antigravity has no hook when an agent starts | `unverified`: the owner's Antigravity review, with `agy` 1.5.27. It shapes only the notes for the shared repository, which checks it | — |

## Left to the builder

- Wording where moved text changes voice to describe an output.
- The order of sections inside a contract, and where the standard's two new
  rules sit in it.
- Test helpers, in the patterns the test files use now.

## Build outline

**Size:** Larger, in two waves. Wave 1 tunes today's text: Small, 4 tasks. Wave 2
builds the layers: Medium, 10 tasks. Before wave 2 starts, wave 1 is merged and
pushed, and Claude Code updates the plugin, so that wave 2's build follows the
tuned text.

## Wave 1 outline

Status: approved 2026-12-10

### Shape

No new units: prose edits, one sentence in the standard, and the budget test.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | Edits 2 and 3 | `steps/review.md` |
| 1.2 | Edit 4 | `skills/build/SKILL.md` |
| 1.3 | Edit 5, in both places, and edit 6 | `skills/brainstorm/SKILL.md`, `templates/spec-review.md`, `templates/branch-review.md` |
| 1.4 | Edit 1, as the standard's new sentence. Edit 7. The budget at 6,600. Version 0.2.3 | `habits.md`, `templates/branch-review.md`, `tests/test-hooks.sh`, `.claude-plugin/plugin.json` |

One group: tasks 1.3 and 1.4 share the branch template.

### Marked risks

None.

### Exact values

- The standard's new sentence, after its list of what a good test is: "No
  change weakens or drops a check."
- In the brainstorm skill's shape, the bullet on copied or tangled code gains
  "with a unit for the whole of each copy".
- Every other edit's new text, as the feedback doc gives it. Edit 1's Grades row
  stays as it is.
- Budget: 6,600. Version: `0.2.3`.

### Checks

| Requirement | Check |
|---|---|
| The budget | `test_startup_text_budget` at 6,600 |
| Each edit is in, and its old text is gone | A search for each edit, run by the builder: its new text in its files, its old text nowhere. Edit 5 in both files |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**Finished** means the four tasks are committed, the checks above pass, and the
version is 0.2.3.

### Inputs most likely to break it

| Input | Test |
|---|---|
| The new sentence takes the startup text over budget | `test_startup_text_budget` |
| An edit changes text that a test pins | The offline tests |

## Wave 2 outline

Status: approved 2026-12-10

**Size:** Medium, 10 tasks.

### Shape

- **Text units:** the contracts and harness rules above. Group 1 writes
  `contracts/standard.md`, `harness/rules.md` and `harness/shell.md`, group 2 the
  other contracts, and group 3 `harness/sandbox.md`.
- **`hooks/agent-start <file>...`,** which replaces `hooks/builder-start`. It
  resolves each file under the plugin's folder, and prints the text of those it
  can read as one `SubagentStart` `additionalContext`, with the JSON built in
  bash as now. Group 1.
- **`review-prep`'s fills:** one table of fill name and plugin file, each read
  whole. Group 1 builds it with `@STANDARD@`, and group 3 adds the rest.
- **`shared-files.txt`:** one path per line. A path that ends in `/` means every
  file under it. Group 4.
- **`tests/test-layers.sh`,** the area `layers`. It joins each file's lines
  before it matches, as `nm_paths` does. Group 4.
- **New rules and their owners:** the architecture, `AGENTS.md`; neutrality,
  `tests/test-layers.sh`; delivery, the hooks and `review-prep`.
- **Large files:** none. The build skill shrinks.
- **Tests** use temporary copies of the plugin, as `tests/test-hooks.sh` and
  `tests/test-review-prep.sh` do now.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | The standard moves to `contracts/standard.md`, with its two new rules. `harness/rules.md` and `harness/shell.md`. The session hook prints the startup text. `review-prep` fills `@STANDARD@` from the file. The budget test covers the startup text. The tests that scan the text scan `contracts/` and `harness/` too | `contracts/standard.md`, `habits.md`, `harness/rules.md`, `harness/shell.md`, `rules.md`, `hooks/session-start`, `bin/review-prep`, `tests/test-hooks.sh`, `tests/test-review-prep.sh`, `tests/test-names.sh`, `tests/test-commands.sh` |
| 1.2 | `hooks/agent-start` for the builder and the reviewer. Both agents and the build skill lose the shell rule. The agents scenario checks what each agent gets | `hooks/agent-start`, `hooks/builder-start` (removed), `hooks/hooks.json`, `agents/builder.md`, `agents/reviewer.md`, `skills/build/SKILL.md`, `tests/test-hooks.sh`, `tests/judge.sh`, `tests/test-scenarios.sh`, `tests/scenarios.sh` |
| 2.1 | `contracts/spec.md`. Brainstorm reads it. Later outlines are written in its form | `contracts/spec.md`, `skills/brainstorm/SKILL.md`, `skills/build/SKILL.md`, `steps/parallel.md` |
| 2.2 | `contracts/findings.md` and `steps/findings.md`. `steps/review.md` and the build skill's step 4 point to it | `contracts/findings.md`, `steps/findings.md`, `steps/review.md`, `skills/build/SKILL.md` |
| 2.3 | `contracts/ledger.md`. The build skill reads it. `steps/review.md` names the reviewers in the review line. The ledger test reads the contract | `contracts/ledger.md`, `skills/build/SKILL.md`, `steps/review.md`, `tests/test-git-steps.sh` |
| 2.4 | Routine and judgment work in `rules.md`, and their models in `harness/rules.md`. The build skill's model paragraph and the fix routing in `steps/findings.md` use them | `rules.md`, `harness/rules.md`, `skills/build/SKILL.md`, `steps/findings.md` |
| 3.1 | `harness/sandbox.md`. `review-prep` fills `@SPECFORM@`, `@GRADES@` and `@SANDBOX@` | `harness/sandbox.md`, `bin/review-prep`, `tests/test-review-prep.sh` |
| 3.2 | Both templates, as designed | `templates/spec-review.md`, `templates/branch-review.md` |
| 4.1 | `shared-files.txt` and `tests/test-layers.sh`, with both harnesses' words. Fix what it finds | `shared-files.txt`, `tests/test-layers.sh` |
| 4.2 | `AGENTS.md`, with the three principles, `README.md`, version 0.3.0, and the sweep | `AGENTS.md`, `README.md`, `.claude-plugin/plugin.json` |

Group 1 is the delivery code, and passes its checks with only the standard and
the harness rules moved. Group 2's tasks all change the build skill. Group 3
needs group 2's contracts. Group 4 comes last, since the sweep checks everything.

### Marked risks

None.

### Exact values

- Paths: `contracts/standard.md`, `contracts/spec.md`, `contracts/findings.md`,
  `contracts/ledger.md`, `harness/rules.md`, `harness/shell.md`,
  `harness/sandbox.md`, `steps/findings.md`, `hooks/agent-start`,
  `shared-files.txt`, `tests/test-layers.sh`.
- Startup text: `rules.md`, `harness/rules.md`, `harness/shell.md`, `habits.md`,
  `contracts/standard.md`, in that order, with `@ROOT@` filled in. A file that is
  missing is skipped.
- `hooks/hooks.json`: `^emce-toolbox:builder$` runs `agent-start` with
  `habits.md`, `contracts/standard.md` and `harness/shell.md`;
  `^emce-toolbox:reviewer$` runs it with `harness/shell.md`.
- Fills: `@STANDARD@` from `contracts/standard.md`, `@SPECFORM@` from
  `contracts/spec.md`, `@GRADES@` from `contracts/findings.md`, `@SANDBOX@` from
  `harness/sandbox.md`. Failure: `fail cannot read <full path>`.
- `## The standard` stays the first line of `contracts/standard.md`.
- The standard's new rules, in its own voice: "Where the spec is silent about an
  input, do what a reasonable user would expect. Never swallow an error that
  nothing handles."
- Budget: 6,600 characters over the startup text, as wave 1 sets it.
- The routine list, in `rules.md` only: "existing patterns, styling,
  straightforward wiring, renames, configuration, docs and routine test
  additions".
- `shared-files.txt`: the list under Layers.
- The neutrality test's words, whole and case-sensitive, grouped by harness:
  - Claude Code: `Claude`, `claude`, `Opus`, `opus`, `Sonnet`, `sonnet`, `Haiku`,
    `Fable`, `EnterWorktree`, `ExitWorktree`, `SendMessage`, `start_session`,
    `run_in_background`, `agy-review`, `Bash tool`, `Edit tool`;
  - Antigravity: `Antigravity`, `antigravity`, `agy`, `Gemini`, `gemini`,
    `flash`, `flash_lite`, `pro`, `invoke_subagent`, `send_message`,
    `define_subagent`, `manage_subagents`, `manage_task`, `run_command`,
    `read_file`, `edit_file`, `write_file`, `search_web`, `ask_question`,
    `BypassSandbox`, `WaitMsBeforeAsync`, `TypeName`, `IsDaemon`,
    `Terminal Sandbox`, `SUBAGENT-STOP`, `always_on`, `inheritCustomizations`,
    `PreInvocation`, `PLUGIN_ROOT`, `conversationId`, `rootConversationId`, and
    the literal `<plugin-root>`.
- The ledger's lines are unchanged, but for the review line in the contract,
  which names no reviewer. `steps/review.md` keeps `gemini <conversation>` and
  `claude <agent id>`.
- Version: `0.3.0`.

### Checks

| Requirement | Check |
|---|---|
| The startup text: five files, in order, `@ROOT@` filled in, a missing one skipped | `test_session_start_prints_the_startup_text` and `test_session_start_with_a_file_missing`, with a stand-in plugin |
| The budget | `test_startup_text_budget` at 6,600, over the five files |
| The builder gets habits, the standard and the shell rule; the reviewer gets the shell rule; no other agent gets anything; quotes, backslashes, tabs and `&` survive | `tests/test-hooks.sh` |
| Agents get that in a real session | `tests/judge.sh` checks a line of each file the agent should get, and that the reviewer gets neither habits nor the standard, with offline tests in `tests/test-scenarios.sh`. Then `tests/scenarios.sh --scenario agents`, run once by this build |
| A compacted build still recovers | `tests/scenarios.sh --scenario compaction`, run once by this build |
| Each prompt holds each file whole, and a file that can't be read fails cleanly | `tests/test-review-prep.sh`: the spec, wave, branch and group prompts hold each file's text; with each file removed in turn, one `fail cannot read <path>` line, exit 1, nothing written |
| Neutral files stay neutral | `tests/test-layers.sh`: every listed path exists, and no listed file holds a listed word. A failure names the file and the word |
| Every path, script, command, skill and agent the text names exists | `tests/test-names.sh` and `tests/test-commands.sh`, scanning `contracts/` and `harness/` too |
| The scripts read the ledger the contract describes | `test_scripts_read_the_ledger_the_skill_describes`, reading `contracts/ledger.md` |
| The commands in the text work | `tests/test-git-steps.sh` |
| One source | The sweep |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep** runs over `rules.md`, `habits.md`, `contracts`, `harness`,
`agents`, `skills`, `steps` and `templates`, with each file's lines joined, as
`nm_paths` in `tests/test-names.sh` does. Searches are case-sensitive unless the
row says otherwise. Each gives the result shown:

| Search | Result |
|---|---|
| `data loss, a security hole or a concurrency bug` | `contracts/spec.md` only |
| `Small: up to 5 tasks` | `contracts/spec.md` only |
| `would build the wrong thing`, `blocks a merge`, `missing rejected alternative` | `contracts/findings.md` only |
| `reasonable user`, `swallow`, `weakens or drops a check` | `contracts/standard.md` only |
| `whole of each copy` | `contracts/spec.md` only |
| `groups in braces` | `harness/shell.md` only |
| `read-only, has no network` | `harness/sandbox.md` only |
| The routine list, exact | `rules.md` only |
| `from a label` | `rules.md` only |
| `sonnet`, any case | `harness/rules.md` only |
| `opus`, any case | `harness/rules.md`, and the `model:` line of each agent |
| `effort`, in the files `shared-files.txt` lists | Only "a large effort", in `rules.md` and the brainstorm skill's description |
| `Ruling: <decision>` | `contracts/ledger.md` only |
| `## The standard` | `contracts/standard.md` only |
| `the form the` | Nothing |

The summary lists every file that states each shared expectation, and confirms
that only its home does.

**Finished** means every task is committed, the checks above pass, and the
version is 0.3.0.

**Hand checks, for the owner:** read the architecture section of `AGENTS.md`;
run `tests/live-smoke.sh`, since Gemini now reads the joined sandbox text; and
run the rest of `tests/scenarios.sh`.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A fill's file missing or unreadable | One `fail` line, exit 1, nothing written |
| A contract that holds `@NAME@`, `&` or backslashes | Fills are literal and in one pass: the prompt holds the text as written |
| A file with quotes, backslashes and tabs given to `agent-start` | Its JSON stays valid, and the text survives |
| A plugin folder whose path has spaces and `&` | The hook tests' stand-in plugin lives at such a path, as now |
| `agent-start` with one file missing, or all of them | It prints the rest, or nothing |
| A neutral file that names a harness tool, even across a line break | `tests/test-layers.sh` fails, naming the file and the word |
| `shared-files.txt` naming a path that doesn't exist, or a folder | The first fails the test. The second covers every file under it |
| A template with a fill that has no file | `review-prep` fails, as an unknown fill does now |
