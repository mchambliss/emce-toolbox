# machine-cleanup: a skill run on request, and a check that suggests it

Status: draft

## Intent and why

Agent sessions leave things behind on the owner's machine: containers, VMs,
simulators, worktrees, branches, build output and transcripts. The owner has a
cleanup procedure, today a lone `SKILL.md` outside the plugin, copied at
`docs/specs/2027-01-02-machine-cleanup/source-skill.md`. This spec moves it into
the plugin as its first skill that runs only on request, and adds a silent check
at session start that suggests it when the machine runs low on disk or memory.

## Goals

1. The owner can start the skill in plain words ("let's run machine-cleanup"), or
   by the skill command each harness lists, in Claude Code, Codex and
   Antigravity.
2. At the start of a new session the owner talks in, when resources are low, the
   agent opens its first reply with a short note that suggests running
   machine-cleanup in another session, and gives the prompt for it.
3. On macOS and Linux alike.

## Non-goals

- Starting the cleanup session for the owner, or running any of it through a
  subagent. The owner starts it, and talks to it directly.
- How the rest of the plugin loads in Antigravity. The owner takes that up in
  another session.
- A row for the skill in `rules.md`.
- Other skills run on request. This one sets the pattern.
- CI. The project has none, and setting one up is a project of its own, whose
  service is the owner's to choose.

## Anti-goals

- A session that starts on a machine with enough disk and memory gets any text
  from the check.
- The note blames a passing process, such as an indexer, a backup or a browser.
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
- Suggesting the skill when resources are low is an exception to "an optional
  feature is never offered", in AGENTS.md. The check's note is the only place it
  is offered.
- The cleanup runs in a session of its own, which the owner starts and talks to
  directly. The note gives the prompt. If the owner asks for the skill inside
  another session, it runs there.
- Disk: suggest below 15% free.
- Memory: suggest below 15% free, but only when processes that look permanent,
  such as long-running VMs and dev tools, hold a real share of it. Passing
  processes of the operating system never count.
- Antigravity gets a `SessionStart` hook for this check now.
- The owner's own "keep this" decisions live outside the plugin, in a local file.
  The skill always protects the emce-toolbox release branches.

## Approach

Three parts, each in the layer the project already uses for its kind:

1. **The skill**, `shared/skills/machine-cleanup/SKILL.md`, beside the others. The
   harnesses list it to the agent, which is how plain words reach it. No
   `rules.md` row is needed.
2. **The check**, a script in `shared/bin/` with its logic in `shared/lib/`, so
   every harness runs the same code. It prints nothing unless resources are low.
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

- `hooks.json` in each harness, and each harness's hook tests;
- `tests/test-names.sh`, which gains a check of every skill's name;
- the README, AGENTS.md and the version.

### Who gets what

| Text | Reaches |
|---|---|
| The skill's name | Every session, through the harness's skill list |
| The skill's description | Every session in Antigravity, and in Claude Code while its skill listing is within budget. Codex, from CLI 0.176.0, lists names only |
| The check's note | A new session, only when resources are low |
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
- The check's logic is pure functions fed by a thin collector, so tests drive it
  with hand-written facts instead of faking the machine.
- A process counts as resident by a fixed list of kinds. A list misses a kind it
  doesn't know, but it never blames a passing process. The skill's own survey
  still covers everything. The list is best effort and easy to extend.
- On Linux, containers run as processes of root, which the check leaves out. Only
  VMs and the owner's dev tools count there.
- The check drops only what it can't read. When a tool is missing or its output
  can't be read, that fact is missing, and the check goes on with the rest. It
  always exits 0.
- Sessions with no owner are kept quiet by the note's own words, which say to
  pass it on only when talking with the owner, and never in a session that runs
  machine-cleanup. No variable is set for them: whether Antigravity passes the
  environment of `agy -p` on to its hooks is unverified, and Codex reviews run
  only when the owner asks. The hand checks below show whether the words hold.
  Codex does pass it on, so a variable is the follow-up if they don't.
- A booted simulator runs as some 200 processes whose resident sizes add up to
  many times its real use, since they share memory. Processes matched by the
  simulator path, of any Apple platform, count as one resident, `Simulator`, aged
  by its oldest process. Its summed size counts toward the share, as an upper
  bound, but the note never shows it, and the note gives no total: it lists each
  resident with its own size, and `Simulator` with none.
- The version goes to 1.3.0, a new feature. The release stays the owner's call.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| `disable-model-invocation: true` removes a skill's description from Claude's context, and plain words can't start it | https://code.claude.com/docs/en/skills.md#control-who-invokes-a-skill | 2027-01-02 |
| Claude Code caps a skill's description at 1,536 characters, and drops the descriptions of the least-used skills first when its listing is over budget | https://code.claude.com/docs/en/skills.md#skill-descriptions-are-cut-short | 2027-01-02 |
| A Claude Code plugin skill runs as `/<plugin>:<skill>` | https://code.claude.com/docs/en/skills.md#how-a-skill-gets-its-command-name | 2027-01-02 |
| Claude Code's `SessionStart` sources are `startup`, `resume`, `clear`, `compact` and `fork`; a hook's plain stdout reaches the model; `timeout` is a hook field | https://code.claude.com/docs/en/hooks#sessionstart | 2027-01-02 |
| Codex mentions a skill with `$` | https://learn.chatgpt.com/docs/build-skills.md | 2027-01-02 |
| Codex takes a plugin's skills from its `skills/`, named `<plugin>:<skill>` | `codex_skills` in `tests/harness-codex.sh`, and `tests/test-manifest.sh` | 2027-01-02 |
| `claude -p --safe-mode` starts with no installed plugins and no hooks | `claude --help`, Claude Code 2.1.358 | 2027-01-02 |
| From CLI 0.176.0, Codex lists only skill names to the model, and `allow_implicit_invocation: false` hides a skill from it | https://learn.chatgpt.com/docs/build-skills.md, and openai/codex `codex-rs/ext/skills/src/provider/host.rs` | 2027-01-02 |
| Codex's `SessionStart` sources are `startup`, `resume`, `clear`, `compact` and `fork`, and its matcher is a regex on the source | https://learn.chatgpt.com/docs/hooks | 2027-01-02 |
| Antigravity skills run by `/<skill>`, by name, or automatically, and no setting makes one manual-only | https://antigravity.google/docs/skills | 2027-01-02 |
| Antigravity's `SessionStart` is a flat list of handlers that runs once per new conversation, whose output `{"injectSteps":[{"systemMessage":{"systemMessage":"…"}}]}` adds a message | `agy-customizations/docs/hooks.md` in agy 1.6.7's built-in skills | 2027-01-02 |
| `df -Pk <path>` prints 1024-byte blocks in the POSIX columns: Used, Available, then the capacity with `%` | POSIX `df`, and a run on macOS | 2027-01-02 |
| macOS `memory_pressure -Q` prints a line `System-wide memory free percentage: <n>%`, after a line about the system's pages | Run on macOS | 2027-01-02 |
| Linux `/proc/meminfo` gives `MemTotal`, and `MemAvailable` since Linux 3.14, in kB | proc_meminfo(5), man7.org | 2027-01-02 |
| macOS `ps` has `etime`, `[[dd-]hh:]mm:ss`, and no `etimes`. Its `comm` is the executable's path | Run on macOS | 2027-01-02 |
| Linux `ps -o comm` cuts names to 15 characters on older procps and kernels, and not on current ones | procps-ng ps(1), man7.org, 2025-04-23 | 2027-01-02 |
| On macOS, a Virtualization.framework VM's guest lives in the process `com.apple.Virtualization.VirtualMachine`. Docker Desktop's Apple backend, Lima, Tart, UTM's Apple backend, vfkit and Podman machine use it | Eclectic Light, 2023-10-21; docker/for-mac#6120; the cirruslabs/tart README | 2027-01-02, from sources; none runs here |
| OrbStack's VM runs as `OrbStack Helper` | `ps` on this Mac | 2027-01-02 |
| A booted iOS simulator runs about 208 processes from paths that hold `/CoreSimulator/`, with resident sizes adding up to 21.8 GB. The always-on simulator services run from `CoreSimulator.framework`, which doesn't match | A spike on this Mac: booted a simulator, read `ps`, shut it down | 2027-01-02 |
| Codex passes its own environment on to every hook, less a fixed list | openai/codex `codex-rs/hooks/src/registry.rs` and `codex-rs/hooks/src/engine/command_runner.rs` | 2027-01-02 |
| The other `vm` and `dev` names in "Values" | — | unverified: best effort, as the author's calls say; the builder checks each one this Mac can run |

## Left to the builder

- The functions' internals, and how the collector reads each value.
- The skill's wording, within its requirements below.
- How the tests fake `PATH` tools, with the project's helpers.

## Build outline

### Size

Medium: 7 tasks in 3 groups, on one branch. The check is the offline tests,
`bash tests/emce-toolbox.test.sh`, run on macOS and on a Linux host. One area
runs with `bash tests/emce-toolbox.test.sh <area>`.

### Shape

| Unit | Responsibility | Interface | Home | Tasks |
|---|---|---|---|---|
| The facts format | What the collector learns, for the judge | Lines of text, below | `shared/lib/resources.sh`, in its header | 1.1, 1.2 |
| `resources_note` | Decides whether to suggest, and words the note | Reads facts on stdin; prints the note or nothing | `shared/lib/resources.sh` | 1.1 |
| `resources_kind` | Says what kind of process it is | `resources_kind <ps comm>`, a path or a name; prints `vm`, `sim`, `dev` or nothing | `shared/lib/resources.sh` | 1.1 |
| `resources_seconds` | Reads a `ps` elapsed time | `resources_seconds <etime>`; prints seconds | `shared/lib/resources.sh` | 1.1 |
| `resources_meminfo` | Reads Linux memory text | Reads `/proc/meminfo` text on stdin; prints the `memory` fact, or nothing | `shared/lib/resources.sh` | 1.1 |
| `resources_df` | Reads `df -Pk` output | Reads it on stdin; prints the `disk` fact, or nothing | `shared/lib/resources.sh` | 1.1 |
| `resource-check` | Collects the facts and prints the note | No arguments; prints the note or nothing; always exits 0 | `shared/bin/resource-check` | 1.2, 2.x |
| Antigravity's `session-start` | Wraps the note as Antigravity's JSON | Prints `{"injectSteps":…}`, or `{}` when there's no note or no `jq` | `antigravity/plugin/hooks/session-start` | 2.3 |

The facts format, one fact a line, fields split by a tab:

```text
disk	<free percent, whole>	<free KiB>	<total KiB>
memory	<free percent, whole>	<total KiB>
resident	<seconds running>	<resident KiB>	<kind>	<name>
```

The collector prints `resident` lines only when memory is below its threshold.
`<name>` is the executable's name without its directory. The simulator's
processes, those of kind `sim`, make one line, with the kind `sim`, the name
`Simulator`, the seconds of its oldest process and the sum of their sizes.
`<kind>` is what `resources_kind` prints. A missing fact means nothing is known
of it, and never suggests.

Rules and their owners:

- The thresholds, the kinds and the note's words: `shared/lib/resources.sh`, once.
- Which session sources run the check: each harness's `hooks.json`.

How tests control their input:

- The pure functions take hand-written facts and text on stdin.
- The collector's tests put fakes of `uname`, `df`, `memory_pressure`, `ps` and
  `lsof` first on `PATH`, with the helpers in `tests/lib.sh`. The fake `uname`
  prints `Darwin`, so these tests take the same path on macOS and Linux.
- On Linux the collector reads `/proc/meminfo` into `resources_meminfo`, and each
  process's working folder with `readlink /proc/<pid>/cwd`. The function is
  tested with text, and `readlink` can be faked. That glue's real run is the
  agent run on a Linux host.

### Groups

**Group 1: the check.**

- 1.1 `shared/lib/resources.sh`, and `tests/test-resources.sh` for its pure
  functions, with the values below.
- 1.2 `shared/bin/resource-check`, and its tests in `tests/test-resources.sh`:
  - disk from `df -Pk "$HOME"`, through `resources_df`;
  - memory from `memory_pressure -Q` on macOS, or `/proc/meminfo` on Linux, by
    what `uname` prints;
  - below the memory threshold only, residents: the owner's processes from `ps`,
    with `resources_kind` and `resources_seconds`. A `vm` or `sim` counts by its kind
    alone. A `dev` counts only when its working folder is under `$HOME`, read
    with `lsof` on macOS or `readlink` on Linux;
  - it drops only what it can't read, as the author's calls say.

**Group 2: the wiring.**

- 2.1 Claude Code: a `SessionStart` entry in `claude-code/plugin/hooks/hooks.json`
  with the matcher `startup|clear` and `"timeout": 10`, that runs
  `bin/resource-check`. The entries there now stay as they are. Tests in
  `tests/test-hooks.sh`, for each source.
- 2.2 Codex: a `SessionStart` entry in `codex/plugin/hooks/hooks.json` with the
  matcher `startup|clear`, `"timeout": 10` and `"additionalContextLimit": 0`,
  that runs `bin/resource-check`. Tests in `tests/test-codex-hooks.sh`, for each
  source.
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
  check's note in "Who gets what". The version, 1.3.0, in the
  three manifests.

### Marked risks

- 3.1, data loss: the skill deletes branches, worktrees, volumes, VMs and files on
  the owner's machine. A dropped rule or trap, or a wrong command, loses data.

### Checks

| Requirement | Check | By |
|---|---|---|
| The note appears only below a threshold, and at exactly 15% not at all | Tests of `resources_note`, at and around each threshold | Test |
| Passing, young and unknown processes never count | Tests of `resources_note` and `resources_kind` | Test |
| Each `vm`, `sim` and `dev` name or path, and a cut Linux name, is matched as "Values" says | Tests of `resources_kind` | Test |
| A missing tool or bad output drops only its fact | Tests of `resource-check` with fakes on `PATH` | Test |
| The simulator's processes make one resident, named without a size, and the note shows no total, alone or beside others | Tests of `resources_note`, and of `resource-check` with a fake `ps` | Test |
| Claude Code and Codex run the check for `startup` and `clear` only, and Antigravity at its `SessionStart` | Hook tests, one per harness, for each source where it has them | Test |
| Antigravity's output is valid JSON, and `{}` with no note or no `jq` | Test | Test |
| The skill exists under its name, with a description of at most 300 characters | The new test in `tests/test-names.sh` | Test |
| The skill names no harness word, and passes the build and the name tests | `test-layers.sh`, `test-names.sh`, `test-commands.sh` and `tools/build`, as they stand | Test |
| The startup text stays within its budget | `test_startup_text_budget`, as it stands | Test |
| The port keeps every step, rule, trap and survey area of the source | An agent compares the two, section by section, and lists anything missing | Agent run |
| The skill protects the release branches and reads the local decisions file | An agent runs the skill's steps 1 to 4 in the emce-toolbox repository, with no removals and with `XDG_CONFIG_HOME` pointed at a temporary folder that holds a decisions file, and confirms both show in Don't touch | Agent run |
| The collector reads real values on both systems | Run `resource-check` with its thresholds raised, in a built copy, on macOS and on a Linux host | Agent run |
| Plain words and the skill command start the skill in each harness | Say "let's run machine-cleanup" in a new session of each, and use the skill command each one lists | Hand check |
| A new session on a low machine opens with the note | Start a session with a threshold raised in a built copy | Hand check |
| A session whose request is to run machine-cleanup doesn't open with the note | With the threshold still raised, start one with `Run machine-cleanup.` | Hand check |
| A Gemini review, a Codex review and an Antigravity subagent's report on a low machine carry no note | Run each with a threshold raised in the installed copy, then put it back | Hand check |

Finished means: every test above passes on macOS and Linux, the builds validate,
the agent runs are done, and the hand checks are handed to the owner in the
closing report.

### Values

| Name | Value |
|---|---|
| Disk threshold | Suggest when Available × 100 < 15 × (Used + Available), on the volume of `$HOME` |
| Memory threshold | Suggest when free × 100 < 15 × total: `memory_pressure -Q`'s percentage on macOS, `MemAvailable` and `MemTotal` on Linux |
| Percent shown | Whole, rounded down |
| Resident age | At least 7,200 seconds running |
| Resident share | Residents together hold at least 10% of total memory |
| Residents named | At most 3: those with sizes, largest first, then `Simulator` if it counts and a place is left |
| Run time | Under 2 seconds; every new hook's timeout is 10 seconds |
| `vm` names, matched exactly on the executable's name | `com.apple.Virtualization.VirtualMachine`, `OrbStack Helper`, `com.docker.virtualization`, `com.docker.krun`, `vfkit`, `krunkit`, `VBoxHeadless`, `VirtualBoxVM`, `prl_vm_app`, `vmware-vmx` |
| `vm` names, matched by prefix | `qemu-system-` |
| `sim` paths | Any process whose path holds `/CoreSimulator/`, which together make the one resident `Simulator`. A path through `CoreSimulator.framework` doesn't match |
| `dev` names, matched exactly | `node`, `bun`, `deno`, `ruby`, `java`, `beam.smp`, `dotnet`, `php` |
| `dev` names, matched as a pattern | `python`, `Python` and `python3`, each alone or with a version after it, such as `python3.12` |
| A cut Linux name | A name of exactly 15 characters also matches any listed name that starts with it |
| The skill's prompt in the note | `Run machine-cleanup.` |

`resources_kind` strips the directory from a path before it matches a name.

The note, where `<reasons>` joins the disk reason and the memory reason with `; `:

```text
Resources are low on this machine: <reasons>. If you are talking with the owner, open your first reply with the note below, then go on with the request. Ignore this if the request is to run machine-cleanup, or if no person is in this session: a subagent, a reviewer, or a session a script started.

Before I begin: <reasons>. You may want to run machine-cleanup in another session first, with this prompt: `Run machine-cleanup.`
```

- Disk reason: `free disk space is down to <n>% (<g> GB free)`.
- Memory reason: `free memory is down to <n>%, and these have run a long time: <name> (<age>, <g> GB), …`. It gives no total. `Simulator` shows as `Simulator (<age>)`, with no size, so a note whose only resident is the simulator reads `…: Simulator (3h)`.
- `<age>` is `<n>d` when at least a day, else `<n>h`, rounded down.
- `<g>` is KiB ÷ 1,048,576, to one decimal place.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A process name with spaces, such as `OrbStack Helper` | `resources_kind` and the collector keep the whole name |
| An elapsed time of each form: `mm:ss`, `hh:mm:ss`, `dd-hh:mm:ss`, and parts of `08` or `09` | `resources_seconds` reads each in base 10 |
| A cut Linux name, such as `qemu-system-aar` | `resources_kind` |
| A path through `CoreSimulator.framework`, the always-on services | `resources_kind` prints nothing |
| `df` output whose filesystem or mount point has spaces, or that wraps onto two lines | `resources_df` reads the two numbers before the field that ends in `%` |
| No `memory_pressure`, no `lsof`, no `ps`, or no `jq` | `resource-check` with fakes: only that fact is missing, exit 0; Antigravity prints `{}` without `jq` |
| No `/proc/meminfo`, or one without `MemAvailable` | `resources_meminfo` with empty or partial input prints nothing |
| Free exactly at 15% | No note |
| A `node` process whose working folder is outside `$HOME` | Doesn't count |
