# machine-cleanup: a skill run on request, and a check that suggests it

Status: draft

## Intent and why

Agent sessions leave things behind on the owner's machine: containers, VMs,
simulators, worktrees, branches, build output and transcripts. The owner has a
cleanup procedure, today a lone `SKILL.md` outside the plugin. This spec moves it
into the plugin as its first skill that runs only on request, and adds a silent
check at session start that suggests it when the machine runs low on disk or
memory.

## Goals

1. The owner can start the skill in plain words ("let's run machine-cleanup"), or
   by its name as a slash or skill command, in Claude Code, Codex and
   Antigravity.
2. At the start of a new session, when resources are low, the agent opens its
   first reply with a short note that suggests running machine-cleanup in another
   session, and gives the prompt for it.
3. On macOS and Linux alike.

## Non-goals

- Starting the cleanup session for the owner, or running any of it through a
  subagent. The owner starts it, and talks to it directly.
- How the rest of the plugin loads in Antigravity. The owner takes that up in
  another session.
- A row for the skill in `rules.md`.
- Other skills run on request. This one sets the pattern.

## Anti-goals

- A session that starts on a machine with enough disk and memory gets any text
  from the check.
- The note blames a passing process, such as an indexer, a backup or a browser.
- The check slows the start of a session enough to notice.
- The skill starts by itself, without the owner asking.

## Constraints

- The startup text of `rules.md` and the files printed with it is at 6,974 of its
  7,000 characters in Claude Code. This work adds nothing to it.
- Everything in `shared/` names nothing of one harness (`tests/test-layers.sh`).
- The scripts run on macOS bash 3.2 and Linux, as AGENTS.md requires.

## The owner's decisions

- The skill stays visible to the agent in every harness. It doesn't use
  `disable-model-invocation` in Claude Code or `allow_implicit_invocation: false`
  in Codex, since both hide it from the agent, so neither plain words nor the
  suggestion would work. Its description says when to use it instead.
- Suggesting the skill when resources are low is an exception to "an optional
  feature is never offered", in AGENTS.md. It is the only case in which the skill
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
   harnesses list its name and description to the agent, which is how plain words
   reach it. No `rules.md` row is needed.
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
`rules/AGENTS.md`, and its one hook, at `PreInvocation`, handles compaction.

The work adds:

- a skill to `shared/skills/`;
- a script to `shared/bin/`, and a library it sources to `shared/lib/`;
- a `SessionStart` entry to each `hooks.json`, and a wrapper hook script to
  Antigravity, whose hook output must be JSON.

Nothing that exists changes, except `hooks.json` in each harness, the README,
AGENTS.md and the version.

### Who gets what

| Text | Reaches |
|---|---|
| The skill's name and description | Every session, through the harness's skill list |
| The check's note | A new session, and only when resources are low |
| The skill's body | Only a session that runs it |

## The author's calls

- The skill names no harness, product or harness folder, to pass the layer test.
  It tells the agent to find each installed harness's session folder itself. The
  release branches are named by how `tools/release` makes them, not by name.
- The local file of the owner's decisions is
  `${XDG_CONFIG_HOME:-$HOME/.config}/emce-toolbox/machine-cleanup.md`, a Markdown
  list. The skill reads it when it exists, and creates it when the owner agrees
  to add to it.
- The skill's body is tightened to the plugin's writing rules while it moves: each
  thing said once, no command an agent can work out, no check dropped.
- The check's logic is pure functions fed by a thin collector, so tests drive it
  with hand-written facts instead of faking the machine.
- A process counts as resident by a fixed list of kinds. A list misses a kind it
  doesn't know, but it never blames a passing process. The skill's own survey
  still covers everything.
- On Linux, containers run as processes of root, which the check leaves out. Only
  VMs and the owner's dev tools count there.
- The check fails silent: when a tool is missing or its output can't be read, it
  prints nothing and exits 0.
- The version goes to 1.3.0, a new feature. The release stays the owner's call.

## Outside facts

| Fact | Shown by | Checked |
|---|---|---|
| `disable-model-invocation: true` removes a skill's description from Claude's context, and plain words can't start it | https://code.claude.com/docs/en/skills.md#control-who-invokes-a-skill | 2027-01-02 |
| Claude Code caps a skill's description at 1,536 characters, and drops the descriptions of the least-used skills first when its listing is over budget | https://code.claude.com/docs/en/skills.md#skill-descriptions-are-cut-short | 2027-01-02 |
| A Claude Code plugin skill runs as `/<plugin>:<skill>` | https://code.claude.com/docs/en/skills.md#how-a-skill-gets-its-command-name | 2027-01-02 |
| Claude Code's `SessionStart` matchers are `startup`, `resume`, `clear`, `compact` and `fork`, and its plain-text stdout reaches the model | https://code.claude.com/docs/en/hooks#sessionstart | 2027-01-02 |
| Codex plugins ship skills in `skills/`, run explicitly with `$<skill>` | https://learn.chatgpt.com/docs/build-skills.md | 2027-01-02 |
| From CLI 0.176.0, Codex lists only skill names to the model, and `allow_implicit_invocation: false` hides a skill from it | https://learn.chatgpt.com/docs/build-skills.md, and the source's `hidden_from_prompt()` | 2027-01-02 |
| Codex's `SessionStart` matcher filters on the source, such as `startup` and `compact` | https://developers.openai.com/codex/hooks | 2027-01-02, from the page's examples, not its full table |
| Antigravity skills run by `/<skill>`, by name, or automatically, and no setting makes one manual-only | https://antigravity.google/docs/skills | 2027-01-02 |
| Antigravity's `SessionStart` is a flat list of handlers, whose output `{"injectSteps":[{"systemMessage":{"systemMessage":"…"}}]}` adds a message | `agy-customizations/docs/hooks.md` in agy 1.6.7's built-in skills | 2027-01-02 |
| `df -Pk <path>` prints 1024-byte blocks in the POSIX columns, Used and Available third and fourth | Run on macOS; POSIX `df -P` | 2027-01-02, macOS; Linux unverified |
| macOS `memory_pressure -Q` prints `System-wide memory free percentage: <n>%` | Run on macOS | 2027-01-02 |
| Linux `/proc/meminfo` gives `MemTotal` and `MemAvailable` in kB | proc(5) | unverified here: the builder checks on a Linux host |
| macOS `ps` has `etime`, `[[dd-]hh:]mm:ss`, and no `etimes`. Its `comm` is the executable's path | Run on macOS | 2027-01-02 |
| Linux `ps -o comm` cuts a name to 15 characters | procps ps(1) | unverified here: the builder checks on a Linux host |
| OrbStack's VM runs as `OrbStack Helper` | `ps` on this Mac | 2027-01-02 |
| The other VM and emulator process names in "Values" | — | unverified: the builder checks each one it can run, and the list stays data that is easy to extend |

## Left to the builder

- The functions' internals, and how the collector reads each value.
- The skill's wording, within its requirements below.
- How the tests fake `PATH` tools for the collector, with the project's helpers.

## Build outline

### Size

Medium: 7 tasks in 3 groups, on one branch.

The project has no CI. Setting one up is a project of its own, whose service is
the owner's to choose, so this spec leaves it out. The check is the offline tests,
`bash tests/emce-toolbox.test.sh`, run on macOS and on a Linux host, and one area
runs with `bash tests/emce-toolbox.test.sh <area>`.

### Shape

| Unit | Responsibility | Interface | Home | Tasks |
|---|---|---|---|---|
| The facts format | What the collector learns, for the judge | Lines of text, below | `shared/lib/resources.sh`, in its header | 1.1, 1.2 |
| `resources_note` | Decides whether to suggest, and words the note | Reads facts on stdin; prints the note or nothing | `shared/lib/resources.sh` | 1.1 |
| `resources_kind` | Says what kind of process a name is | `resources_kind <name>` prints `vm`, `dev` or nothing | `shared/lib/resources.sh` | 1.1 |
| `resources_seconds` | Reads a `ps` elapsed time | `resources_seconds <etime>` prints seconds | `shared/lib/resources.sh` | 1.1 |
| `resources_meminfo` | Reads Linux memory text | Reads `/proc/meminfo` text on stdin; prints the `memory` fact | `shared/lib/resources.sh` | 1.1 |
| `resource-check` | Collects the facts and prints the note | No arguments; prints the note or nothing; always exits 0 | `shared/bin/resource-check` | 1.2, 2.x |
| Antigravity's `session-start` | Wraps the note as Antigravity's JSON | Prints `{"injectSteps":…}`, or `{}` when there's no note or no `jq` | `antigravity/plugin/hooks/session-start` | 2.3 |

The facts format, one fact a line, fields split by a tab:

```text
disk	<free percent, whole>	<free KiB>
memory	<free percent, whole>	<total KiB>
resident	<seconds running>	<resident KiB>	<kind>	<name>
```

The collector prints `resident` lines only when memory is below its threshold.
A missing fact means nothing is known of it, and never suggests.

Rules and their owners:

- The thresholds, the kinds and the note's words: `shared/lib/resources.sh`, once.
- Which session sources run the check: each harness's `hooks.json`.

Tests control their input through the pure functions, fed hand-written facts and
text. The collector's tests put fakes of `df`, `ps`, `memory_pressure` and `lsof`
first on `PATH`, with the helpers in `tests/lib.sh`.

### Groups

**Group 1: the check.**

- 1.1 `shared/lib/resources.sh`, and `tests/test-resources.sh` for its
  functions: the facts format, `resources_note`, `resources_kind`,
  `resources_seconds` and `resources_meminfo`, with the values below.
- 1.2 `shared/bin/resource-check`, and its tests in `tests/test-resources.sh`:
  - disk from `df -Pk "$HOME"`;
  - memory from `memory_pressure -Q` on macOS, or `/proc/meminfo` on Linux;
  - below the memory threshold only, residents: the owner's processes from `ps`.
    A `vm` counts by its name alone. A `dev` counts only when its working folder
    is under `$HOME`, read with `lsof` on macOS or `/proc/<pid>/cwd` on Linux;
  - it fails silent, as the author's calls say.

**Group 2: the wiring.**

- 2.1 Claude Code: a `SessionStart` entry in `claude-code/plugin/hooks/hooks.json`
  with the matcher `startup|clear` that runs `bin/resource-check`. Tests in
  `tests/test-hooks.sh`.
- 2.2 Codex: a `SessionStart` entry in `codex/plugin/hooks/hooks.json` with the
  matcher `startup` that runs `bin/resource-check`, with `"timeout": 10` and
  `"additionalContextLimit": 0` like its others. Tests in
  `tests/test-codex-hooks.sh`.
- 2.3 Antigravity: `antigravity/plugin/hooks/session-start`, and a `SessionStart`
  list in `antigravity/plugin/hooks.json` that runs it, with `"timeout": 10`.
  Tests in `tests/test-antigravity-hooks.sh`.

**Group 3: the skill and the docs.**

- 3.1 `shared/skills/machine-cleanup/SKILL.md`, ported from the owner's
  `/Users/michael/Development/machine-cleanup/SKILL.md`, with every step, rule,
  trap and survey area it has. It:
  - has the frontmatter `name: machine-cleanup` and a description that says to use
    it only when the owner asks to clean up the machine, or to suggest it when
    resources are low, and never unprompted. At most 300 characters;
  - names no harness, product or harness folder;
  - protects the release branches that `tools/release` makes in the emce-toolbox
    repository, one for each harness;
  - reads and offers to add to the local file of the owner's decisions.
- 3.2 The README: a row in "What you can ask for", the check in "What it does
  without asking", and the new files in "What's inside". AGENTS.md: the
  exception to "never offered", and the check's note in "Who gets what". The
  version, 1.3.0, in the three manifests.

### Marked risks

None. The check only reads, and the skill's removals are the owner's to approve
when it runs.

### Checks

| Requirement | Check | By |
|---|---|---|
| The note appears only below a threshold | Tests of `resources_note`, at and around each threshold | Test |
| Passing and young processes never count | Tests of `resources_note` and `resources_kind` | Test |
| The check prints nothing when a tool is missing or its output is bad | Tests of `resource-check` with fakes on `PATH` | Test |
| Each harness runs the check for a new session only | Hook tests, one per harness, for each source | Test |
| Antigravity's output is valid JSON, and `{}` without `jq` | Test | Test |
| The skill exists, is found by name, and names no harness | `test-names.sh` and `test-layers.sh`, as they stand | Test |
| The startup text stays within its budget | `test_startup_text_budget`, as it stands | Test |
| The collector reads real values on both systems | Run `resource-check` with its thresholds raised in a copy, on macOS and on a Linux host | Agent run |
| Plain words start the skill in each harness | Say "let's run machine-cleanup" in a new session of each | Hand check |
| A new session on a low machine opens with the note | Start a session with a threshold raised in a built copy | Hand check |

Finished means: every test above passes on macOS and Linux, the builds validate,
and the agent run and hand checks are done or handed to the owner in the report.

### Values

| Name | Value |
|---|---|
| Disk threshold | Below 15% free, where free is Available ÷ (Used + Available) on the volume of `$HOME` |
| Memory threshold | Below 15% free: `memory_pressure -Q` on macOS, `MemAvailable ÷ MemTotal` on Linux |
| Resident age | At least 7,200 seconds running |
| Resident share | Residents together hold at least 10% of total memory |
| Residents named | At most 3, largest first, each with its age and size |
| Run time | Under 2 seconds; every hook's timeout is 10 seconds |
| `vm` names, matched on the executable's name, by prefix where Linux cuts it | `OrbStack Helper`, `com.docker.virtualization`, `com.docker.krun`, `qemu-system-`, `limactl`, `colima`, `vfkit`, `krunkit`, `tart`, `VBoxHeadless`, `VirtualBoxVM`, `launchd_sim`, `prl_vm_app`, `vmware-vmx` |
| `dev` names | `node`, `bun`, `deno`, `python`, `python3`, `ruby`, `java`, `beam.smp`, `dotnet`, `php` |
| The skill's prompt in the note | `Run machine-cleanup.` |

The note, where `<reasons>` joins the disk reason and the memory reason with `; `:

```text
Resources are low on this machine: <reasons>. Open your first reply with the note below, then go on with the request.

Before I begin: <reasons>. You may want to run machine-cleanup in another session first, with this prompt: `Run machine-cleanup.`
```

- Disk reason: `free disk space is down to <n>% (<g> GB free)`.
- Memory reason: `free memory is down to <n>%, and long-running processes hold <g> GB: <name> (<age>, <g> GB), …`.
- `<age>` is whole days when at least a day, else whole hours. `<g>` is GB to one
  decimal place.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A process name with spaces, such as `OrbStack Helper` | `resources_kind` and the collector keep the whole name |
| An elapsed time of each form: `mm:ss`, `hh:mm:ss`, `dd-hh:mm:ss` | `resources_seconds` |
| A cut Linux name, such as `qemu-system-aar` | `resources_kind` matches by prefix |
| `df` output whose filesystem name has spaces, or that wraps onto two lines | The collector reads the last line's fields from the end |
| No `memory_pressure`, no `/proc/meminfo`, no `lsof`, or no `jq` | Nothing is printed, exit 0; Antigravity prints `{}` |
| Free exactly at 15% | No note: only below suggests |
| A `node` process in `/Applications` with its working folder outside `$HOME` | Doesn't count |
