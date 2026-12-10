# emce-toolbox

A Claude Code plugin for design, build and review. Its product is text that
agents read. Every word costs context in each session that loads it.

## Architecture

Every change follows this, because both harnesses will share the neutral
layers from one repository.

| Layer | Holds | Home |
|---|---|---|
| Contracts | What each output must be | `contracts/` |
| Shared rules | How the owner's session works, and how any agent works | `rules.md`, `habits.md` |
| Harness rules | What only Claude Code needs, in sessions, agents and review prompts | `harness/` |
| Procedures | The steps one role follows | `skills/`, `steps/`, `agents/`, `templates/` |

- `shared-files.txt` lists the harness-neutral files. A neutral file names
  actions and kinds of work, never a tool, model, setting or product of one
  harness. It names the plugin's files only as `${CLAUDE_PLUGIN_ROOT}/<path>`,
  `@ROOT@/<path>` or a path from its own folder, and its skills and agents as
  `emce-toolbox:<name>`. Files in `contracts/` and `harness/` name no plugin
  file: most reach readers as pasted text, where no path from their folder
  resolves, and agents and review prompts get them with placeholders unfilled.
- Neutral rules, habits and contracts stay plain Markdown, with no frontmatter
  or harness markers.
- **Native forms stay native.** Shared text uses only the forms above, which a
  tested script will map for the other harness. It is never flattened to a form
  neither harness prefers.
- **Push before pull.** Shared text reaches a role by a hook or a fill where it
  can, and by a read only when a task starts, never partway through.
- **Name actions, not tools.** Neutral text names actions and kinds of work.
  Harness rules map them to tools and settings.
- **One source.** A rule that more than one role shares lives in its layer, and
  reaches roles by a hook, a fill or a read, never a copy.
- A reviewer judges only against a contract or the spec being built, and
  whoever writes that output receives the contract. A review template says only
  how to check. A rule only in a role's own file is never graded. A role that
  relies on part of an output names it as the contract does.
- For a new or changed rule, put it in its layer first. For a contract, check
  that every role that writes, checks or relies on it still gets it, and keep
  "Who gets what" current. A new term of one harness joins the lists in
  `tests/test-layers.sh`.

### Who gets what

Who gets each text holds for every harness. How it gets there belongs to the
harness: here, `hooks/session-start`, `hooks/hooks.json`, the fills in
`bin/review-prep`, and the reads in procedures.

| Text | Reaches |
|---|---|
| `rules.md`, `harness/rules.md`, `harness/shell.md`, `habits.md`, `contracts/standard.md` | Every session |
| `habits.md`, `contracts/standard.md`, `harness/shell.md` | The builder |
| `harness/shell.md` | The reviewer agent |
| `contracts/standard.md`, `contracts/findings.md`, `harness/sandbox.md` | Every review prompt |
| `contracts/spec.md` | Spec and outline review prompts, and whoever writes a spec or an outline |
| `contracts/streams.md` | Review prompts of a parallel plan or a stream's outline, and whoever writes or runs a parallel plan: its design session, the coordinator and each stream |
| `contracts/findings.md` | Whoever handles findings |
| `contracts/ledger.md` | The build session |

## Writing the plugin's text

- Say each thing once, in one file. `rules.md` holds short rules and triggers.
  A skill or steps file holds the procedure for one moment.
- Keep only what is true for any project. Name no kind of app, test system,
  language, CI service or outside infrastructure.
- Prefer lists and tables to paragraphs.
- Put text where it is used, unless more than one role shares it. Avoid other
  pointers to another section or file.
- Add text for a case only when it is likely, or costly to get wrong. An agent
  can work out the rest. Decline review findings that ask for more.
- A procedure that is an algorithm goes in a script with tests, not in prose.
- An optional feature loads only when the owner asks for it. It is never
  offered, and `rules.md` holds no more than its trigger.
- Write no text for upgrades or other passing states.
- Dry-run every command before it goes into the text.
- The files that `hooks/session-start` prints share a size budget, which
  `test_startup_text_budget` enforces. Raise it only on the owner's word.

## Tests

| To | Run |
|---|---|
| Run the offline tests | `bash tests/emce-toolbox.test.sh` |
| Run one area, such as `manifest` | `bash tests/emce-toolbox.test.sh <area>` |
| Check the manifests | `claude plugin validate .` |
| Check that Gemini's sandbox holds, on the owner's Antigravity account | `tests/live-smoke.sh` |
| Check requests, agents and compaction in real sessions, on the owner's Claude account | `tests/scenarios.sh` |
| Run part of that: `requests`, one request such as `bug`, `agents` or `compaction` | `tests/scenarios.sh --scenario <name>` |
| Change how often each runs, or how many sessions run at once | `tests/scenarios.sh --runs <n> --jobs <n>` |

Only the owner, or a session running a build that calls for them, runs
`tests/live-smoke.sh` and `tests/scenarios.sh`.

Scripts must run on macOS bash 3.2 and on Linux. Run the tests on both. On
Linux they need `git`, `jq` and `perl`.

Tests pin interface text: commands, paths, file names and ledger lines. They
don't pin prose.

## Releases

Raise `version` in `.claude-plugin/plugin.json` with each release, or installed
copies don't update.
