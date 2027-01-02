# machine-cleanup: a skill run on request, and a check that suggests it

Status: approved 2027-01-02

## Intent and why

Agent sessions leave things behind on the owner's machine: containers, VMs,
simulators, worktrees, branches, build output and transcripts. The owner has a
cleanup procedure, today a lone `SKILL.md` outside the plugin, copied at
`docs/specs/2027-01-02-machine-cleanup/source-skill.md`. This spec moves it into
the plugin as its first skill that runs only on request, and adds a silent check
at session start that suggests it when the machine runs low on disk space.

## Goals

1. The owner can start the skill in plain words ("let's run machine-cleanup"), or
   by the skill command each harness lists, in Claude Code, Codex and
   Antigravity.
2. At the start of a new session the owner talks in, when disk space is low, the
   agent opens its first reply with a short note that suggests running
   machine-cleanup in another session, and gives the prompt for it.
3. On macOS and Linux alike.

## Non-goals

- A memory check. The owner cut it: its cost outweighs its benefit.
- Starting the cleanup session for the owner, or running any of it through a
  subagent. The owner starts it, and talks to it directly.
- How the rest of the plugin loads in Antigravity. The owner takes that up in
  another session.
- A row for the skill in `rules.md`.
- Other skills run on request. This one sets the pattern.
- CI. The project has none, and setting one up is a project of its own, whose
  service is the owner's to choose.

## Anti-goals

- A session that starts on a machine with enough disk space gets any text from
  the check.
- The note lands in a review, a subagent's report, or any other session that
  doesn't talk to the owner.
- The check slows the start of a session enough to notice.
- The skill starts by itself, without the owner asking.

## Constraints

- The startup text of `rules.md` and the files printed with it is at 6,974 of its
  7,000 characters in Claude Code. This work adds nothing to it.
- Everything in `shared/` names none of the words in `tests/test-layers.sh`'s
  lists.
- The scripts run on macOS bash 3.2 and Linux, as AGENTS.md requires.

## The owner's decisions

- The skill stays visible to the agent in every harness. It doesn't use
  `disable-model-invocation` in Claude Code or `allow_implicit_invocation: false`
  in Codex, since both hide it from the agent, so plain words would stop working.
- Suggesting the skill when disk space is low is an exception to "an optional
  feature is never offered", in AGENTS.md. The check's note is the only place it
  is offered.
- The cleanup runs in a session of its own, which the owner starts and talks to
  directly. The note gives the prompt. If the owner asks for the skill inside
  another session, it runs there.
- Suggest it below 15% free disk space.
- No memory check.
- Antigravity gets a `SessionStart` hook for this check now.
- The owner's own "keep this" decisions live outside the plugin, in a local file.
  The skill always protects the emce-toolbox release branches.

## Approach

Three parts, each in the layer the project already uses for its kind:

1. **The skill**, `shared/skills/machine-cleanup/SKILL.md`, beside the others. The
   harnesses list it to the agent, which is how plain words reach it. No
   `rules.md` row is needed.
2. **The check**, a script in `shared/bin/` with its logic in `shared/lib/`, so
   every harness runs the same code. It prints nothing unless disk space is low.
3. **The wiring**, a `SessionStart` entry in each harness's `hooks.json` that runs
   the check only for a new session.

The alternatives were dropped with the owner: starting a session of the harness
from the skill, and a subagent that surveys and reports. Both add machinery the
owner doesn't want.

## Design

Today, `shared/` holds the skills and the scripts every harness shares, and each
`<harness>/plugin/hooks/` holds that harness's hooks. Claude Code and Codex print
the startup text from a `SessionStart` hook. Antigravity includes it through
`rules/AGENTS.md`, and its one hook, at `PreInvocation`, handles compaction. The
plugin's outside reviews start sessions with no owner in them: `agy-review` runs
`agy -p`, and `steps/codex.md` runs `codex exec`. Both load the owner's installed
plugins. `claude-review` runs with `--safe-mode`, which loads none.

The work adds:

- a skill to `shared/skills/`;
- a script to `shared/bin/`, and a library it sources to `shared/lib/`;
- a `SessionStart` entry to each `hooks.json`, and a wrapper hook script to
  Antigravity, whose hook output must be JSON.

The work changes, beyond those:

- `hooks.json` in each harness, each harness's hook tests, and
  `tests/test-scenarios.sh`;
- `tests/test-names.sh`, which gains a check of every skill's name;
- the README, AGENTS.md and the version.

### Who gets what

| Text | Reaches |
|---|---|
| The skill's name | Every session, through the harness's skill list |
| The skill's description | Every session in Antigravity, and in Claude Code while its skill listing is within budget. Codex, from CLI 0.176.0, lists names only |
| The check's note | A new session, only when disk space is low |
| The skill's body | Only a session that runs it |

Since Codex shows the agent only names, the name `machine-cleanup` must say what
the skill does by itself.

## The author's calls

- The skill names none of the words in `tests/test-layers.sh`'s lists: no
  harness, no harness product and no harness folder. It tells the agent to find
  each installed harness's session folder itself. The release branches are named
  by how `tools/release` makes them. Other products, such as Docker, OrbStack,
  Xcode or Tart, stay named.
- The skill is an exception to AGENTS.md's "Name no kind of app, test system,
  language, CI service or outside infrastructure": its job is those things.
  AGENTS.md records this beside the exception to "never offered".
- The local file of the owner's decisions is
  `${XDG_CONFIG_HOME:-$HOME/.config}/emce-toolbox/machine-cleanup.md`, a Markdown
  list. The skill reads it when it exists, and creates it when the owner agrees
  to add to it.
- The skill's body is tightened to the plugin's writing rules while it moves:
  each thing said once, no command an agent can work out. It keeps every step,
  rule, trap and survey area of the source. The source already covers macOS and
  Linux.
- The check's logic is two pure functions, so tests drive it with hand-written
  text instead of faking the machine. A thin script runs `df` and calls them.
- "Free" means what `df` reports as available now. On macOS that leaves out
  purgeable space, such as local Time Machine snapshots, which Finder counts as
  available, so near the threshold the note can appear while Finder shows more
  than 15% free. No portable command reports purgeable space.
- The check fails silent: when `df` is missing or its output can't be read, it
  prints nothing. It always exits 0.
- Sessions with no owner are kept quiet by the note's own words, which say to
  pass it on only when talking with the owner, and never in a session that runs
  machine-cleanup. No variable is set for them: whether Antigravity passes the
  environment of `agy -p` on to its hooks is unverified, and Codex reviews run
  only when the owner asks. The hand checks below show whether the words hold.
  Codex does pass it on, so a variable is the follow-up if they don't.
- The version goes to 1.3.0, a new feature. The release stays the owner's call.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| `disable-model-invocation: true` removes a skill's description from Claude's context, and plain words can't start it | https://code.claude.com/docs/en/skills.md#control-who-invokes-a-skill | 2027-01-02 |
| Claude Code caps a skill's description at 1,536 characters, and drops the descriptions of the least-used skills first when its listing is over budget | https://code.claude.com/docs/en/skills.md#skill-descriptions-are-cut-short | 2027-01-02 |
| A Claude Code plugin skill runs as `/<plugin>:<skill>` | https://code.claude.com/docs/en/skills.md#how-a-skill-gets-its-command-name | 2027-01-02 |
| Claude Code's `SessionStart` sources are `startup`, `resume`, `clear`, `compact` and `fork`; a hook's plain stdout reaches the model; `timeout` is a hook field | https://code.claude.com/docs/en/hooks#sessionstart | 2027-01-02 |
| `claude -p --safe-mode` starts with no installed plugins and no hooks | `claude --help`, Claude Code 2.1.358 | 2027-01-02 |
| Codex mentions a skill with `$` | https://learn.chatgpt.com/docs/build-skills.md | 2027-01-02 |
| Codex takes a plugin's skills from its `skills/`, named `<plugin>:<skill>` | `codex_skills` in `tests/harness-codex.sh`, and `tests/test-manifest.sh` | 2027-01-02 |
| From CLI 0.176.0, Codex lists only skill names to the model, and `allow_implicit_invocation: false` hides a skill from it | https://learn.chatgpt.com/docs/build-skills.md, and openai/codex `codex-rs/ext/skills/src/provider/host.rs` | 2027-01-02 |
| Codex's `SessionStart` sources are `startup`, `resume`, `clear`, `compact` and `fork`, and its matcher is a regex on the source | https://learn.chatgpt.com/docs/hooks | 2027-01-02 |
| Codex passes its own environment on to every hook, less a fixed list | openai/codex `codex-rs/hooks/src/registry.rs` and `codex-rs/hooks/src/engine/command_runner.rs` | 2027-01-02 |
| Antigravity skills run by `/<skill>`, by name, or automatically, and no setting makes one manual-only | https://antigravity.google/docs/skills | 2027-01-02 |
| Antigravity's `SessionStart` is a flat list of handlers that runs once per new conversation, whose output `{"injectSteps":[{"systemMessage":{"systemMessage":"…"}}]}` adds a message | `agy-customizations/docs/hooks.md` in agy 1.6.7's built-in skills | 2027-01-02 |
| `df -Pk <path>` prints 1024-byte blocks in the POSIX columns: Used, Available, then the capacity with `%` | POSIX `df`, and a run on macOS | 2027-01-02 |

## Left to the builder

- The functions' internals.
- The skill's wording, within its requirements below.
- How the tests fake `df`, with the project's helpers.

## Build outline

### Size

Medium: 7 tasks in 3 groups, on one branch. It is Medium for its reach across
three harnesses, not its logic. The check is the offline tests,
`bash tests/emce-toolbox.test.sh`, run on macOS and on a Linux host. One area
runs with `bash tests/emce-toolbox.test.sh <area>`.

### Shape

| Unit | Responsibility | Interface | Home | Tasks |
|---|---|---|---|---|
| `disk_space` | Reads `df -Pk` output | Reads it on stdin; prints `<free KiB> <total KiB>`, or nothing | `shared/lib/disk.sh` | 1.1 |
| `disk_note` | Decides whether to suggest, and words the note | `disk_note <free KiB> <total KiB>`; prints the note or nothing | `shared/lib/disk.sh` | 1.1 |
| `disk-check` | Runs `df` on the volume of `$HOME` and prints the note | No arguments; prints the note or nothing; always exits 0 | `shared/bin/disk-check` | 1.2, 2.x |
| Antigravity's `session-start` | Wraps the note as Antigravity's JSON | Prints `{"injectSteps":…}`, or `{}` when there's no note or no `jq` | `antigravity/plugin/hooks/session-start` | 2.3 |

Rules and their owners:

- The threshold and the note's words: `shared/lib/disk.sh`, once.
- Which session sources run the check: each harness's `hooks.json`.

Tests give the two functions hand-written `df` output and numbers. The script's
tests put a fake `df` first on `PATH`, with the helpers in `tests/lib.sh`.

### Groups

**Group 1: the check.**

- 1.1 `shared/lib/disk.sh`, and `tests/test-disk.sh` for its two functions, with
  the values below.
- 1.2 `shared/bin/disk-check`, and its tests in `tests/test-disk.sh`: the note
  from a fake `df`, and nothing when `df` is missing or prints what
  `disk_space` can't read.

**Group 2: the wiring.**

- 2.1 Claude Code: a `SessionStart` entry in `claude-code/plugin/hooks/hooks.json`
  with the matcher `startup|clear` and `"timeout": 10`, that runs
  `bin/disk-check`. The entries there now stay as they are. Tests in
  `tests/test-hooks.sh`, for each source.
- 2.2 Codex: a `SessionStart` entry in `codex/plugin/hooks/hooks.json` with the
  matcher `startup|clear`, `"timeout": 10` and `"additionalContextLimit": 0`,
  that runs `bin/disk-check`. Tests in `tests/test-codex-hooks.sh`, for each
  source, and the Codex hook list in `tests/test-scenarios.sh`.
- 2.3 Antigravity: `antigravity/plugin/hooks/session-start`, and a `SessionStart`
  list in `antigravity/plugin/hooks.json` that runs it, with `"timeout": 10`.
  Tests in `tests/test-antigravity-hooks.sh`.

**Group 3: the skill and the docs.**

- 3.1 `shared/skills/machine-cleanup/SKILL.md`, ported from
  `docs/specs/2027-01-02-machine-cleanup/source-skill.md`, with every step, rule,
  trap and survey area it has. It:
  - has the frontmatter `name: machine-cleanup` and a description that says to use
    it only when the owner asks to clean up the machine, and never unprompted. At
    most 300 characters;
  - names none of the words in `tests/test-layers.sh`'s lists;
  - protects the release branches that `tools/release` makes in the emce-toolbox
    repository, one for each harness;
  - reads, and offers to add to, the local file of the owner's decisions;
  - rewords what the source holds that the build or the tests reject: any `{{`,
    such as Docker's `--format '{{…}}'`; any hyphenated lowercase word in
    backticks, such as `test-results` or `trash-put`, which `nm_scripts` in
    `tests/test-names.sh` reads as a plugin script; and any `$VAR` in a `bash`
    block, which `tests/test-commands.sh` rejects.

  `tests/test-names.sh` gains a test that every `skills/<folder>/SKILL.md` in each
  built plugin has `name: <folder>`, and that machine-cleanup's description has
  at most 300 characters.
- 3.2 The README: a row in "What you can ask for", the check in "What it does
  without asking", the new files in "What's inside", "four hooks" in "Install in
  Codex", and the `hooks/` row, which says what Antigravity's hooks do. AGENTS.md:
  the two exceptions in the author's calls and the owner's decisions, and the
  check's note in "Who gets what". The version, 1.3.0, in the three manifests.

### Marked risks

- 3.1, data loss: the skill deletes branches, worktrees, volumes, VMs and files on
  the owner's machine. A dropped rule or trap, or a wrong command, loses data.

### Checks

| Requirement | Check | By |
|---|---|---|
| The note appears only below the threshold, and at exactly 15% not at all | Tests of `disk_note`, at and around the threshold | Test |
| `df` output of each likely form is read, and bad output gives nothing | Tests of `disk_space` | Test |
| A missing `df`, or output it can't read, prints nothing and exits 0 | Tests of `disk-check` with a fake `df` | Test |
| Claude Code and Codex run the check for `startup` and `clear` only, and Antigravity at its `SessionStart` | Hook tests, one per harness, for each source where it has them | Test |
| Antigravity's output is valid JSON, and `{}` with no note or no `jq` | Test | Test |
| The skill exists under its name, with a description of at most 300 characters | The new test in `tests/test-names.sh` | Test |
| The skill names no harness word, and passes the build and the name tests | `test-layers.sh`, `test-names.sh`, `test-commands.sh` and `tools/build`, as they stand | Test |
| The startup text stays within its budget | `test_startup_text_budget`, as it stands | Test |
| The port keeps every step, rule, trap and survey area of the source | An agent compares the two, section by section, and lists anything missing | Agent run |
| The skill protects the release branches and reads the local decisions file | An agent runs the skill's steps 1 to 4 in the emce-toolbox repository, with no removals and with `XDG_CONFIG_HOME` pointed at a temporary folder that holds a decisions file, and confirms both show in Don't touch | Agent run |
| The check reads the real disk on both systems | Run `disk-check` with its threshold raised, in a built copy, on macOS and on a Linux host | Agent run |
| Plain words and the skill command start the skill in each harness | Say "let's run machine-cleanup" in a new session of each, and use the skill command each one lists | Hand check |
| A new session on a low machine opens with the note | Start a session with the threshold raised in a built copy | Hand check |
| A session whose request is to run machine-cleanup doesn't open with the note | With the threshold still raised, start one with `Run machine-cleanup.` | Hand check |
| A Gemini review, a Codex review and an Antigravity subagent's report on a low machine carry no note | Run each with the threshold raised in the installed copy, then put it back | Hand check |

Finished means: every test above passes on macOS and Linux, the builds validate,
the agent runs are done, and the hand checks are handed to the owner in the
closing report.

### Values

| Name | Value |
|---|---|
| Threshold | Suggest when free × 100 < 15 × total, where free is Available and total is Used + Available, on the volume of `$HOME` |
| Percent shown | Whole, rounded down |
| GB shown | KiB ÷ 1,048,576, to one decimal place, rounded down |
| Run time | Under 1 second; every new hook's timeout is 10 seconds |
| The skill's prompt in the note | `Run machine-cleanup.` |

The note:

```text
Disk space is low on this machine: free disk space is down to <n>% (<g> GB free). If you are talking with the owner, open your first reply with the note below, then go on with the request. Ignore this if the request is to run machine-cleanup, or if no person is in this session: a subagent, a reviewer, or a session a script started.

Before I begin: free disk space is down to <n>% (<g> GB free). You may want to run machine-cleanup in another session first, with this prompt: `Run machine-cleanup.`
```

### Inputs most likely to break it

| Input | Test |
|---|---|
| `df` output whose filesystem or mount point has spaces, or that wraps onto two lines | `disk_space` reads the two numbers before the field that ends in `%` |
| `df` output with no data line, or with text where the numbers go | `disk_space` prints nothing |
| No `df`, or no `jq` | `disk-check` prints nothing, exit 0; Antigravity prints `{}` without `jq` |
| Free exactly at 15% | No note |
| A total of 0 | No note, and no division by zero |
