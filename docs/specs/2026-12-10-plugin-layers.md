# Layers: one source for every shared expectation

Status: draft

## Intent and why

Roles in the plugin work to expectations that are copied by hand from file to
file, and the copies drift:

- The spec writer is told to give exact values, the files each group touches
  and what is left to the builder. The spec reviewer checks none of them.
- The code reviewer grades a missing test by whether the spec gave that check to
  an agent run or a person. The spec writer is never told it can.
- Grades are defined in three files, the sandbox paragraph in both review
  templates, and the plain-shell rule in three files.
- The Antigravity plugin says the same things in other words. Its `rules.md`
  matches this one's only 73% word for word.

The standard already works the right way: one file, delivered to every role by a
hook or by `review-prep`. This work gives every shared expectation that
treatment, and divides the plugin into layers that a second harness can adopt.
The next step brings the Antigravity plugin into one repository with this one.

## Goals

1. Each expectation that more than one role shares lives in one file. It
   reaches every role that writes, checks or relies on it, by delivery, never by
   a copy.
2. A reviewer judges only against a contract, and whoever writes that output
   receives the same contract. A rule that lives only in a role's own file is
   never graded.
3. The harness-neutral files are listed, name nothing of one harness, and a test
   holds them to that. Harness mechanics stay in harness files.
4. `AGENTS.md` states the architecture as the rule for every later change.
5. The gaps above are closed.
6. Version 0.3.0.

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
- In the plugin's text, Claude Code fills in `${CLAUDE_PLUGIN_ROOT}` only in
  skills. Steps files name their neighbors by "this file's folder".
- Gemini and Codex reviewers get only the prompt file.

## Approaches

| | Approach | Verdict |
|---|---|---|
| A | Keep the layout. Add a rule and a table of writer–reviewer pairs to `AGENTS.md` | Rejected: careful hand-syncing is what produced the gaps |
| B | Contracts and shared rules in files of their own, delivered at run time by hooks, `review-prep` and reads | Picked by the owner. It is how the standard already works |
| C | Copy shared text into the shipped files before each release, with a test that they are current | Rejected: two copies of each text in the repository, easy to edit the wrong one, and text needed only sometimes loads every time |
| — | Skills pull in contracts with `!` command lines | Dropped: a blocking permission rule or `disableSkillShellExecution` stops the whole skill loading, and Cowork replaces the line |

## Design

### Today

Text is divided by role. Startup text is `rules.md` and `habits.md`. Each skill,
steps file, agent and template holds its own copy of whatever else it needs. Only
the standard is shared by delivery: `hooks/session-start` and
`hooks/builder-start` print `habits.md`, and `review-prep` copies its
`## The standard` section into review prompts.

### Layers

| Layer | Holds | Home |
|---|---|---|
| Contracts | What each output must be | `contracts/` |
| Shared rules | How the owner's session works, and how any agent works | `rules.md`, `habits.md` |
| Harness rules | What only Claude Code needs, in every session and agent | `harness/` |
| Procedures | The steps one role follows | `skills/`, `steps/`, `agents/`, `templates/` |

`shared-files.txt` lists the harness-neutral files: `rules.md`, `habits.md`,
`contracts/`, `skills/brainstorm/SKILL.md`, `skills/diagnose/SKILL.md`,
`skills/foundations/SKILL.md`, `steps/closing-report.md`, `steps/findings.md`,
`templates/branch-review.md` and `templates/spec-review.md`.

A neutral file names no tool, model or product of one harness. It names the
plugin's own files only as `${CLAUDE_PLUGIN_ROOT}/<path>`, `@ROOT@/<path>` or a
path from its own folder, and its skills and agents as `emce-toolbox:<name>`. The
shared repository will map those forms for each harness.

### Contracts

Each describes the output, not the role that writes it, as the standard does.

| File | Holds | From |
|---|---|---|
| `contracts/standard.md` | The standard, unchanged | `habits.md`, `## The standard` |
| `contracts/spec.md` | Sizes and the form each takes, waves, status lines, what a marked risk is, and the form of a spec and its outline | The brainstorm skill's Sizes table less its review column, Waves, and The form of a spec, with the gap fixes below |
| `contracts/findings.md` | The grades for a spec or outline and for a group or branch, how a missing check is graded, and what isn't a finding | The spec template's Grades, Not findings and its rule on facts; the branch template's Grades, Missing checks and its paragraph of non-findings; the Grades row of `steps/review.md` |
| `contracts/ledger.md` | The ledger's path, its lines and what each means | The build skill's "The ledger" |

These move into `contracts/spec.md` from the spec template's checks, so that the
writer gets them:

- every requirement reaches a task, and every task traces to a requirement;
- each requirement's check says who runs it: a test, an agent run, or a person,
  as a hand check;
- no placeholders;
- each choice about an interface, a dependency, a data format or a migration is a
  stated decision;
- independent subsystems get specs of their own;
- the outside facts table holds every fact a decision rests on, such as versions,
  APIs, platform capabilities and limits.

### Harness rules

| File | Holds | From |
|---|---|---|
| `harness/rules.md` | The model and effort for each kind of work, and plain shell commands | `rules.md`, Subagents; the shell rule in the builder, the reviewer and the build skill |
| `harness/sandbox.md` | What an outside reviewer's sandbox allows | Both templates' sandbox paragraphs, joined |

What routine and judgment work are is neutral. It moves from the build skill to
`rules.md`, with the rule to judge it from the work, not from a label in a spec.
`harness/rules.md` gives each kind its model.

### Procedures

| Change | Files |
|---|---|
| Brainstorm reads `contracts/spec.md` before it sizes or writes a spec, after "just dive in" too. It keeps its steps, the review column as its rule for step 8, and its handover list | `skills/brainstorm/SKILL.md` |
| A later wave's outline is written to `contracts/spec.md` | The build skill's Finish step 3, and At a pause step 2 in `steps/parallel.md` |
| Findings handling leaves running reviews. `steps/findings.md` holds the findings table less its Grades row, the fix pass and the risks. `steps/review.md` runs reviewers and points to it, and so does the build skill's step 4 | `steps/findings.md`, `steps/review.md`, `skills/build/SKILL.md` |
| A fix list goes to a builder on the routine model and effort only when every fix is routine work | `steps/findings.md` |
| The build skill reads `contracts/ledger.md` at Start, before step 1. Its model paragraph uses the kinds of work from `rules.md` and the models from `harness/rules.md`. It keeps "Add ledger lines with the Edit tool" | `skills/build/SKILL.md` |
| The spec template fills in the standard, the form, the grades and the sandbox. Its own checks are only what a reviewer adds: two readings, guesses, contradictions, facts that look wrong, and the wave scope | `templates/spec-review.md` |
| The branch template fills in the grades and the sandbox. The order of its checks stays | `templates/branch-review.md` |
| The builder and reviewer agents lose the shell rule | `agents/builder.md`, `agents/reviewer.md` |

Roles that rely on the ledger keep naming its lines, as they do now.

### Delivery

| Text | Reaches | Through |
|---|---|---|
| `rules.md`, `harness/rules.md`, `habits.md`, `contracts/standard.md` | Every session, in that order | `hooks/session-start` |
| `habits.md`, `contracts/standard.md`, `harness/rules.md` | The builder | `hooks/agent-start` |
| `harness/rules.md` | The reviewer agent | `hooks/agent-start` |
| `contracts/standard.md`, `contracts/findings.md`, `harness/sandbox.md` | Every review prompt | `review-prep`: `@STANDARD@`, `@GRADES@`, `@SANDBOX@` |
| `contracts/spec.md` | Spec and outline review prompts | `review-prep`: `@SPECFORM@` |
| `contracts/spec.md` | Whoever writes a spec or an outline | A read from brainstorm, build and parallel sessions |
| `contracts/findings.md` | Whoever handles findings | A read from `steps/findings.md` |
| `contracts/ledger.md` | The build session | A read from the build skill |

`review-prep` reads each file whole. A file it can't read is
`fail cannot read <path>`, and nothing is written. `hooks/agent-start` takes the
files to print as arguments, prints those it can read, and prints nothing when it
can read none.

### `AGENTS.md`

A section `## Architecture`, before "Writing the plugin's text", says that every
change follows it, and holds:

- the layers table;
- that `shared-files.txt` lists the neutral files, and what a neutral file may
  name;
- one source: a rule that more than one role shares lives in its layer, and
  reaches roles by a hook, a fill or a read, never a copy;
- a reviewer judges only against a contract, and whoever writes that output
  receives it; a rule only in a role's own file is never graded; a role that
  relies on part of an output names it as the contract does;
- the delivery table;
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
- Needs the owner's word at approval: the startup budget rises from 5,500 to
  6,200 characters.

## My own calls

- The folders are `contracts/` and `harness/`. The standard keeps its name, in
  `contracts/standard.md`.
- The ledger is a contract: scripts, reviewers, the closing report and landing
  rely on its lines.
- Findings handling leaves `steps/review.md`, so that both harnesses can share
  it.
- What routine and judgment work are goes in `rules.md`, in the startup text:
  only the owner's session routes work, and the build skill and findings handling
  both use it. That and the shell rule are why the budget rises.
- The plain-shell rule lives once, in `harness/rules.md`. Every session, the
  builder and the reviewer get it. The reviewer getting it at start is new; it
  still gets no habits.
- Fill names are one word, as `review-prep`'s pattern requires.
- `shared-files.txt` is the one list of neutral files. The test reads it, and so
  will the shared repository.
- The neutrality test checks a list of words. It misses rewording, so reviews
  still check the rule.
- Claude's wording is the source. Settling the Antigravity plugin's drifted
  wording waits for the shared repository.

## Outside facts

| Fact | Source | Checked |
|---|---|---|
| Claude Code fills in `${CLAUDE_PLUGIN_ROOT}` in a plugin skill's text. A file read with the Read tool isn't a skill | https://code.claude.com/docs/en/skills.md, the table of variables: "Substituted only in plugin skills" | 2026-12-10 |
| A hook's `additionalContext` and plain output are capped at 10,000 characters. Over that, the agent gets a file path and a preview of 2,000 characters | https://code.claude.com/docs/en/hooks.md, output limits | 2026-12-10 |
| A `SubagentStart` hook can add context, matched on the agent's type, such as `^emce-toolbox:builder$` | hooks.md, and today's builder hook: `test_builder_gets_the_habits` and `tests/scenarios.sh --scenario agents` | 2026-12-10 |
| A skill's `!` command line that permissions don't allow stops the skill loading. `disableSkillShellExecution` turns them off, and Cowork replaces them | skills.md, "Inject dynamic context" | 2026-12-10 |
| Installed Claude Code | `claude --version`: 2.1.341 | 2026-12-10 |

## Left to the builder

- Wording where moved text changes voice to describe an output.
- The order of sections inside a contract.
- Test helpers, in the patterns the test files use now.

## Build outline

**Size:** Medium, 10 tasks, one wave.

### Shape

- **Text units:** the contracts and harness rules above. Group 1 writes
  `contracts/standard.md` and `harness/rules.md`, group 2 the other contracts,
  and group 3 `harness/sandbox.md`.
- **`hooks/agent-start <file>...`,** which replaces `hooks/builder-start`. It
  resolves each file under the plugin's folder, and prints the text of those it
  can read as one `SubagentStart` `additionalContext`, with the JSON built in
  bash as now. Group 1.
- **`review-prep`'s fills:** one table of fill name and plugin file, each read
  whole. Group 1 builds it with `@STANDARD@`, and group 3 adds the rest.
- **`shared-files.txt`:** one path per line. A path that ends in `/` means every
  file under it. Group 4.
- **`tests/test-layers.sh`,** the area `layers`. Group 4.
- **New rules and their owners:** the architecture, `AGENTS.md`; neutrality,
  `tests/test-layers.sh`; delivery, the hooks and `review-prep`.
- **Large files:** none. The build skill shrinks.
- **Tests** use temporary copies of the plugin, as `tests/test-hooks.sh` and
  `tests/test-review-prep.sh` do now.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | The standard moves to `contracts/standard.md`. `harness/rules.md`. The session hook prints the startup text. `review-prep` fills `@STANDARD@` from the file. The budget test covers the startup text. The tests that scan the text scan `contracts/` and `harness/` too | `contracts/standard.md`, `habits.md`, `harness/rules.md`, `rules.md`, `hooks/session-start`, `bin/review-prep`, `tests/test-hooks.sh`, `tests/test-review-prep.sh`, `tests/test-names.sh` |
| 1.2 | `hooks/agent-start` for the builder and the reviewer. The agents lose the shell rule | `hooks/agent-start`, `hooks/hooks.json`, `agents/builder.md`, `agents/reviewer.md`, `tests/test-hooks.sh`, the comment in `tests/scenarios.sh` |
| 2.1 | `contracts/spec.md`. Brainstorm reads it. Later outlines are written to it | `contracts/spec.md`, `skills/brainstorm/SKILL.md`, `skills/build/SKILL.md`, `steps/parallel.md` |
| 2.2 | `contracts/findings.md` and `steps/findings.md`. `steps/review.md` and the build skill's step 4 point to it | `contracts/findings.md`, `steps/findings.md`, `steps/review.md`, `skills/build/SKILL.md` |
| 2.3 | `contracts/ledger.md`. The build skill reads it. The ledger test reads the contract | `contracts/ledger.md`, `skills/build/SKILL.md`, `tests/test-git-steps.sh` |
| 2.4 | Routine and judgment work in `rules.md`, and their models in `harness/rules.md`. The build skill's model paragraph and the fix routing in `steps/findings.md` use them | `rules.md`, `harness/rules.md`, `skills/build/SKILL.md`, `steps/findings.md` |
| 3.1 | `harness/sandbox.md`. `review-prep` fills `@SPECFORM@`, `@GRADES@` and `@SANDBOX@` | `harness/sandbox.md`, `bin/review-prep`, `tests/test-review-prep.sh` |
| 3.2 | Both templates, as designed | `templates/spec-review.md`, `templates/branch-review.md` |
| 4.1 | `shared-files.txt` and `tests/test-layers.sh`. Fix what it finds | `shared-files.txt`, `tests/test-layers.sh` |
| 4.2 | `AGENTS.md`, `README.md`, version 0.3.0, and the sweep | `AGENTS.md`, `README.md`, `.claude-plugin/plugin.json` |

Group 1 is the delivery code, and passes its checks with only the standard
moved. Group 2's tasks all change the build skill. Group 3 needs group 2's
contracts. Group 4 comes last, since the sweep checks everything.

### Marked risks

None.

### Exact values

- Paths: `contracts/standard.md`, `contracts/spec.md`, `contracts/findings.md`,
  `contracts/ledger.md`, `harness/rules.md`, `harness/sandbox.md`,
  `steps/findings.md`, `hooks/agent-start`, `shared-files.txt`,
  `tests/test-layers.sh`.
- Startup text: `rules.md`, `harness/rules.md`, `habits.md`,
  `contracts/standard.md`, in that order, with `@ROOT@` filled in. A file that is
  missing is skipped.
- `hooks/hooks.json`: `^emce-toolbox:builder$` runs `agent-start` with
  `habits.md`, `contracts/standard.md` and `harness/rules.md`;
  `^emce-toolbox:reviewer$` runs it with `harness/rules.md`.
- Fills: `@STANDARD@` from `contracts/standard.md`, `@SPECFORM@` from
  `contracts/spec.md`, `@GRADES@` from `contracts/findings.md`, `@SANDBOX@` from
  `harness/sandbox.md`. Failure: `fail cannot read <full path>`.
- `## The standard` stays the first line of `contracts/standard.md`.
- Budget: 6,200 characters over the startup text, on the owner's word.
- The routine list, in `rules.md` only: "existing patterns, styling,
  straightforward wiring, renames, configuration, docs and routine test
  additions".
- `shared-files.txt`: the list under Layers.
- The neutrality test's words, case-sensitive and whole: `Claude`, `Antigravity`,
  `Gemini`, `Opus`, `Sonnet`, `Haiku`, `Fable`, `EnterWorktree`, `ExitWorktree`,
  `SendMessage`, `start_session`, `run_in_background`, `agy-review`,
  `Bash tool`, `Edit tool`.
- The ledger's lines are unchanged.
- Version: `0.3.0`.

### Checks

| Requirement | Check |
|---|---|
| The startup text: four files, in order, `@ROOT@` filled in, a missing one skipped | `test_session_start_prints_the_startup_text` and `test_session_start_with_a_file_missing`, with a stand-in plugin |
| The budget | `test_startup_text_budget` at 6,200, over the four files |
| The builder gets habits, the standard and harness rules; the reviewer gets harness rules; no other agent gets anything; quotes, backslashes, tabs and `&` survive | `tests/test-hooks.sh` |
| Agents get that in a real session | `tests/scenarios.sh --scenario agents`, run once by this build |
| A compacted build still recovers | `tests/scenarios.sh --scenario compaction`, run once by this build |
| Each prompt holds each file whole, and a file that can't be read fails cleanly | `tests/test-review-prep.sh`: the spec, wave, branch and group prompts hold each file's text; with each file removed in turn, one `fail cannot read <path>` line, exit 1, nothing written |
| Neutral files stay neutral | `tests/test-layers.sh`: every listed path exists, and no listed file holds a listed word. A failure names the file and the word |
| Every path, script, skill and agent the text names exists | `tests/test-names.sh`, scanning `contracts/` and `harness/` too |
| The scripts read the ledger the contract describes | `test_scripts_read_the_ledger_the_skill_describes`, reading `contracts/ledger.md` |
| The commands in the text work | `tests/test-git-steps.sh` |
| One source | The sweep |
| The plugin loads | `claude plugin validate .` |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**The sweep** runs over `rules.md`, `habits.md`, `contracts`, `harness`,
`agents`, `skills`, `steps` and `templates`, with each file's lines joined, as
`nm_paths` in `tests/test-names.sh` does. Each search gives the result shown:

| Search | Result |
|---|---|
| `data loss, a security hole or a concurrency bug` | `contracts/spec.md` only |
| `Small: up to 5 tasks` | `contracts/spec.md` only |
| `would build the wrong thing`, `blocks a merge`, `missing rejected alternative` | `contracts/findings.md` only |
| `Keep each shell command plain` | `harness/rules.md` only |
| `read-only, has no network` | `harness/sandbox.md` only |
| The routine list, exact | `rules.md` only |
| `from a label` | `rules.md` only |
| `Opus`, `Sonnet` | `harness/rules.md` and `skills/build/SKILL.md` |
| `Ruling: <decision>` | `contracts/ledger.md` only |
| `## The standard` | `contracts/standard.md` only |
| `the form the` | Nothing |

The summary lists every file that states each shared expectation, and confirms
that only its home does.

**Finished** means every task is committed, the checks above pass, and the
version is 0.3.0.

**Hand checks, for the owner:** read the architecture section of `AGENTS.md`,
and run the rest of `tests/scenarios.sh`.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A fill's file missing or unreadable | One `fail` line, exit 1, nothing written |
| A contract that holds `@NAME@`, `&` or backslashes | Fills are literal and in one pass: the prompt holds the text as written |
| A file with quotes, backslashes and tabs given to `agent-start` | Its JSON stays valid, and the text survives |
| A plugin folder whose path has spaces and `&` | The hook tests' stand-in plugin lives at such a path, as now |
| `agent-start` with one file missing, or all of them | It prints the rest, or nothing |
| A neutral file that names a harness tool | `tests/test-layers.sh` fails, naming the file and the word |
| `shared-files.txt` naming a path that doesn't exist, or a folder | The first fails the test. The second covers every file under it |
| A template with a fill that has no file | `review-prep` fails, as an unknown fill does now |
