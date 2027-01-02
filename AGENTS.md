# emce-toolbox

A plugin for design, build and review, built for each harness from one source.
Its product is text that agents read. Every word costs context in each session
that loads it.

## Layout

| Folder | Holds |
|---|---|
| `shared/` | What every harness's plugin holds, laid out as in a built plugin |
| `common/` | What two harnesses need and the third doesn't, laid out as in a built plugin |
| `<harness>/plugin/` | What only that harness's plugin holds, laid out the same way |
| `gaps.toml` | Each harness's words for each gap in the shared text |
| `<harness>/build.toml` | How that harness's plugin is built and released, in TOML 1.0. Each key is optional, and no other is allowed: `branch`, the branch it is released on, when that isn't the harness's name; `takes`, a list of the paths under `common/` that it takes; and `forms`, what it says in place of each shared form |
| `tools/` | The scripts that build and release |
| `tests/` | The tests, which check the built plugins |
| `docs/` | Specs, which no built plugin holds |
| `.claude-plugin/` | The marketplace file, which points Claude Code at the branch `claude-code` |

- Three harnesses: `claude-code`, `antigravity` and `codex`.
- Codex installs from the branch `codex-plugin`, through `codex/plugin/.agents/plugins/marketplace.json`.
- A harness has one name everywhere, such as `claude-code`: its folder, its
  branch and the scripts' argument. Its files stay two folders down, since
  Antigravity would take folders at the first level for a set of plugins.
- Codex's branch is the exception, named in `codex/build.toml`. Codex installs by
  cloning `main` and checking out the branch there, which fails when `main` has
  a folder of the branch's name.
- `tools/build` makes a harness's plugin from `shared/` and `<harness>/plugin/`,
  with the forms written and the gaps filled in, plus the files of `common/` that
  the `takes` of `<harness>/build.toml` names, `README.md` and `LICENSE`. It fails
  when `<harness>/build.toml` is missing or holds what it can't use, when
  `gaps.toml` holds what it can't use, when both folders hold the same file, when
  `takes` names a path `common/` doesn't hold, when a taken file is also in
  `shared/` or `<harness>/plugin/`, when a harness has a fill for a gap that its
  text doesn't have, and when shared or taken Markdown has an unfilled gap or a
  stray `{{`.
- Never edit a built plugin. Change its source, and build again.
- In the sections after this one, a plugin's file goes by its path in a built
  plugin.

### Where a plugin's file goes

| The file | Goes in |
|---|---|
| Says the same in every harness | `shared/` |
| Differs only in words that a harness forces | `shared/`, with a gap for those words |
| Has a format or a job that only one harness has, such as its hooks | `<harness>/plugin/` |
| Holds code that a script of each harness needs | `shared/lib/`, which those scripts source |
| Is needed by two of the three harnesses | `common/`, and each of the two names it in its `takes` |

A rule that every harness needs is in `shared/`. In a gap's words, or a file that
only one harness has, the others would miss it.

### Gaps

- A gap is `{{<name>}}` in a Markdown file in `shared/`, or in a taken Markdown file
  of `common/`. Its name has lowercase letters, digits and hyphens.
- `gaps.toml`, in TOML 1.0, has a table for each gap, `[<name>]`. Each key in it
  names a harness, or several joined by `, `, such as `"antigravity, codex"`. Its
  text, less one final line break, fills the gap there.
- Every harness whose shared or taken Markdown has the gap is named once in its
  table, even when its fill is empty, and no other harness is. The build fails
  otherwise, and fails every harness when `gaps.toml` holds anything else.
- Any other `{{` in that Markdown fails the build too.
- A gap holds only what a harness forces: a tool, a command, a path or a setting.
  The rule around it stays in the shared text.
- Add one only when no wording suits every harness. Many make the text hard to
  read.

### Forms

A form is how shared Markdown names a plugin's file, skill or agent. Claude Code's
build leaves forms alone. Each `{ from = '…', to = '…' }` in the `forms` of another
harness's `build.toml` is a form and what the build writes instead, in their
order. Each is on one line, and its `from` and `to` are each one line of text. A
form that matches nothing in that harness's shared and taken Markdown fails the
build. The build leaves the words that fill a gap alone. Codex's `forms` write
`${CLAUDE_PLUGIN_ROOT}/`, the plugin's agents and its `bin/` scripts as its own
paths and words, and then `git -C "<main checkout>" ` as `git `, since its commands
run with `workdir` set. Antigravity's `forms` write `${CLAUDE_PLUGIN_ROOT}/` and `@ROOT@/`,
and leave out `emce-toolbox:`.

| Form | Only in | Since |
|---|---|---|
| `${CLAUDE_PLUGIN_ROOT}/` | Skills | Antigravity and Codex count folders up from there |
| `@ROOT@/` | `rules.md` and `habits.md` | The `hooks/session-start` of Claude Code and Codex fills it in, only in the startup text |

## Architecture

Every change follows this, because the harnesses share the neutral layers.

| Layer | Holds | Home |
|---|---|---|
| Contracts | What each output must be | `contracts/` |
| Shared rules | How the owner's session works, and how any agent works | `rules.md`, `habits.md` |
| Harness rules | What the harness needs, in sessions, agents and review prompts | `harness/` |
| Procedures | The steps one role follows | `skills/`, `steps/`, `agents/`, `templates/` |

- Every file in `shared/` is harness-neutral. It names actions and kinds of work,
  never a tool, model, setting or product of one harness. It names the plugin's
  files only as `${CLAUDE_PLUGIN_ROOT}/<path>`, `@ROOT@/<path>` or a path from its
  own folder, and its skills and agents as `emce-toolbox:<name>`. Files in
  `contracts/` and `harness/` name no plugin file: most reach readers as pasted
  text, where no path from their folder resolves, and agents and review prompts
  get them with placeholders unfilled.
- Neutral rules, habits and contracts stay plain Markdown, with no frontmatter
  or harness markers.
- **Native forms stay native.** Shared text uses only the forms above, which the
  build writes as a harness's own where it has them. It is never flattened to a
  form no harness prefers.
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

Who gets each text holds for every harness. The fills in `bin/review-prep` and the
reads in procedures are the same in each. The rest belongs to the harness:

- in Claude Code, `hooks/session-start` and `hooks/hooks.json`;
- in Antigravity, `rules/AGENTS.md`, which includes the text (agents get all of it
  too, so it says which parts they follow), and `hooks/session-start` through
  `hooks.json` for `bin/disk-check`;
- in Codex, `hooks/session-start` and `hooks/hooks.json` for the startup text and
  `bin/disk-check`, and `hooks/agent-start` at SubagentStart, which gives every
  subagent, the reviewer and unrelated ones too, `habits.md`,
  `contracts/standard.md`, `harness/worktree.md` and `harness/shell.md`.

| Text | Reaches |
|---|---|
| `rules.md`, `harness/rules.md`, `harness/shell.md`, `habits.md`, `contracts/standard.md` | Every session |
| `bin/disk-check`'s note | Every new session (`startup` and `clear` in Claude Code and Codex; `SessionStart` in Antigravity), only when free disk space is below 15% |
| `habits.md`, `contracts/standard.md`, `harness/shell.md` | The builder |
| `harness/shell.md` | The reviewer agent |
| `harness/worktree.md` | In Antigravity and Codex: every session, the builder and the reviewer agent |
| `contracts/standard.md`, `contracts/findings.md`, `harness/sandbox.md` | Every review prompt |
| `contracts/spec.md` | Spec and outline review prompts, and whoever writes a spec or an outline |
| `contracts/streams.md` | Review prompts of a parallel plan or a stream's outline, and whoever writes or runs a parallel plan: its design session, the coordinator and each stream |
| `contracts/findings.md` | Whoever handles findings |
| `contracts/ledger.md` | The build session |

## When to change the plugin

Every build turns up something. Change the plugin only when all three hold:

- its text or a script is missing or wrong. An agent that ignored clear text
  doesn't count, unless there is a better mechanism, not just firmer wording;
- the problem could happen in any project;
- it shipped a defect, or showed up in more than one build.

## Writing the plugin's text

- Say each thing once, in one file. `rules.md` holds short rules and triggers.
  A skill or steps file holds the procedure for one moment.
- Keep only what is true for any project. Name no kind of app, test system,
  language, CI service or outside infrastructure, except in
  `skills/machine-cleanup/SKILL.md`, whose job is those things on the owner's
  machine.
- Prefer lists and tables to paragraphs.
- Put text where it is used, unless more than one role shares it. Avoid other
  pointers to another section or file.
- Add text for a case only when it is likely, or costly to get wrong. An agent
  can work out the rest. Decline review findings that ask for more.
- A procedure that is an algorithm goes in a script with tests, not in prose.
- An optional feature loads only when the owner asks for it. It is never
  offered, and `rules.md` holds no more than its trigger. On the owner's word,
  `bin/disk-check`'s note when free disk space is below 15% is the one
  exception, and the only place `machine-cleanup` is offered.
- Write no text for upgrades or other passing states.
- Dry-run every command before it goes into the text.
- The files that `hooks/session-start` prints share a size budget, which
  `test_startup_text_budget` enforces: 7,000 characters in Claude Code, and 8,000
  in Codex on the owner's word. Raise it only on the owner's word.

## Building and testing

| To | Run |
|---|---|
| Build a plugin, in `.build/<harness>` | `tools/build <harness>` |
| Run the offline tests | `bash tests/emce-toolbox.test.sh` |
| Run one area, such as `manifest` | `bash tests/emce-toolbox.test.sh <area>` |
| Check Claude Code's manifests, after a build | `claude plugin validate .` and `claude plugin validate .build/claude-code` |
| Check Antigravity's plugin, after a build | `agy plugin validate --strict .build/antigravity` |
| Check that the sandboxes of both outside reviewers hold, on the owner's accounts | `tests/live-smoke.sh` |
| Check one of them: `gemini` or `claude` | `tests/live-smoke.sh <reviewer>` |
| Check requests, agents and compaction in real sessions, on the owner's Claude account | `tests/scenarios.sh` |
| Check requests and agents in Antigravity, on the owner's account there | `tests/scenarios.sh --harness antigravity` |
| Check requests and agents in Codex, `parallel` too, on the owner's account there: it installs the built plugin and takes back only what it added | `tests/scenarios.sh --harness codex` |
| Check parallel sessions in the Codex desktop app, which run as Desktop chats and nowhere else | The owner has a Desktop chat follow `tests/codex-parallel-run.md` |
| Run part of one: `requests`, one request such as `bug`, `agents`, or `compaction` in Claude Code | `tests/scenarios.sh --scenario <name>` |
| Change how often each runs, or how many sessions run at once | `tests/scenarios.sh --runs <n> --jobs <n>` |

Only the owner, or a session running a build that calls for them, runs
`tests/live-smoke.sh` and `tests/scenarios.sh`.

The plugin's scripts and the tests must run on macOS bash 3.2 and on Linux. The
tools in `tools/` need Python 3.14 or later, and use only its standard library,
each in one file. Run the tests on both. On Linux they need `git`, `jq`, `perl`
and `python3`.

Codex has no validate command.

A harness's `tests/harness-<harness>.sh` gives `tests/scenarios.sh` its interface,
which the header of that script documents. `harness_done` takes back what
`harness_ready` changed outside the run's folder.

Every test shares three built plugins: Claude Code's, in `PLUGIN`, Antigravity's, in
`ANTIGRAVITY`, and Codex's, in `CODEX`. A test copies one before it changes anything there.

Tests pin interface text: commands, paths, file names and ledger lines. They
don't pin prose.

## Releases

Raise `version` with each release, or installed copies don't update. All three
plugins have the same one, in `claude-code/plugin/.claude-plugin/plugin.json`,
`antigravity/plugin/plugin.json` and `codex/plugin/plugin.json`.

Once that is on `main`, and only on the owner's word:

1. `tools/release <harness>` commits that harness's plugin, built from `HEAD`, to the
   local branch of its name, or the one that `branch` in its `build.toml` names.
   Run it for `claude-code`, `antigravity` and `codex`. Nothing else ever goes on
   those branches. The branch `codex-plugin` holds Codex's marketplace file, so its
   plugin installs from there.
2. Push all four. They land together or not at all:

   ```bash
   git push --atomic origin main claude-code antigravity codex-plugin
   ```
