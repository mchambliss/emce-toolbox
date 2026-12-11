# Codex as a third harness

Status: draft

## Intent and why

This repository builds one plugin for Claude Code and one for Antigravity, from
one source. The owner also works in Codex, and wants the same plugin there, with
the same tuned text. Codex becomes a third harness: a third folder, built and
released like the other two.

## Goals

1. **Parity.** Codex's plugin does all that the other two do: specs, builds,
   outside reviews, parallel sessions and an optional third reviewer.
2. **One source.** Text that harnesses share lives once. What only some harnesses
   share lives once too, and each harness that needs it takes it.
3. **Native plugins.** Codex's plugin speaks Codex's language: its tools, its
   paths, its hooks and its way of naming skills.
4. **The others lose nothing.** Claude Code's and Antigravity's plugins change
   only as an outline lists.
5. **No drift.** The build or a test stops each kind of drift under Staying in
   step. Where neither can, a review does.
6. **Simple installs.** Codex's install is two commands, with no step to repeat
   after an update beyond trusting changed hooks.

## Non-goals

- Better wording. Shared text changes only to put in a gap, or as an outline
  lists.
- Codex's cloud tasks, its IDE extension, ChatGPT Work, and Windows.
- CI, as in `docs/specs/2026-12-09-one-standard.md`.

## Anti-goals

- Shared text bent into words no harness would choose.
- A rule inside a gap, where other harnesses miss it.
- So many gaps that the shared text is hard to read.
- A file copied between two harness folders.

## Constraints

- `AGENTS.md`. Scripts run on macOS bash 3.2 and on Linux, with `git`, `jq` and
  `perl`.
- Nothing under `docs/` is pushed.
- Codex 0.177.1, on the owner's account and settings, with
  `approvals_reviewer = "auto_review"`.

## Approaches

| | Approach | Verdict |
|---|---|---|
| A | A `codex/` harness folder, built and released as the other two are | Picked: the only one that keeps native plugins |
| — | Install Claude Code's plugin in Codex as it is, which Codex accepts | Dropped: its text names Claude Code's tools |

Within A, for a file that two of the three harnesses need:

| | Approach | Verdict |
|---|---|---|
| A1 | A `common/` folder, and a list of what each harness takes from it | Picked by the owner |
| A2 | Move such files to `shared/` | Dropped: plugins would hold files they never use |
| A3 | Symlinks from one harness folder into another | Dropped: easy to miss when reading a folder |

For parallel streams in Codex:

| | Approach | Verdict |
|---|---|---|
| P1 | Subagents in three tiers: coordinator, stream, then the stream's builder and reviewer | Picked by the owner |
| P2 | Top-level threads started with `codex exec --worktree` | Dropped: the threads didn't show in the desktop app, and nothing wakes the coordinator when one ends |

## Design

### Today

`tools/build <harness>` makes a plugin from `shared/` and `<harness>/plugin/`. It
writes the harness's forms in shared Markdown, then fills each gap from
`<harness>/gaps/`. A file may be in only one of the two folders. Two harnesses
exist: `claude-code` and `antigravity`. `tools/release` commits a built plugin to
the branch of its name.

Some text and scripts already serve two harnesses and sit in one harness's
folder or in `shared/`:

| Serves | Now in |
|---|---|
| Codex reviews, `steps/codex.md`, and `codex_check` | `shared/`, named by every plugin |
| `bin/claude-review` | `antigravity/plugin/` |
| `bin/agy-review` | `claude-code/plugin/` |
| Ten gap fills for working in a worktree from another folder | `antigravity/gaps/` |
| How commands reach a worktree, in `harness/shell.md` | `antigravity/plugin/` |
| The loop that prints the startup text and fills in `@ROOT@` | `claude-code/plugin/hooks/session-start` |

Codex would need each of these, but Codex reviews.

### `common/`

- `common/` is laid out as a built plugin is. It holds files that two harnesses
  need and the third doesn't.
- `<harness>/takes` lists what that harness takes from it. Each line is a path
  under `common/`.
- A taken path under `gaps/` fills that gap, as if it were in `<harness>/gaps/`.
  Any other taken path goes into the plugin at that path.
- The build writes forms and fills gaps in taken Markdown, as it does in
  `shared/`.
- A file in `common/` that fewer than two harnesses take belongs elsewhere. A
  test says so.

### Codex

Each row is a fact of Codex that the spikes showed, and what its plugin does
about it. The spikes are in `docs/reports/2026-12-11-codex-spikes.md` and
`docs/reports/2026-12-11-codex-desktop-spike.md`.

| Codex | So its plugin |
|---|---|
| Reads `.codex-plugin/plugin.json`, `skills/` and `hooks/hooks.json` | Has those |
| Puts no plugin's `bin/` on the model's path, and gives the model's commands no plugin variable | Its startup text says what `<plugin>` is, and its text runs each script as `<plugin>/bin/<script>` |
| Names a plugin's skills `<plugin>:<skill>`, and resolves a skill's relative paths from its folder | Keeps `emce-toolbox:` for skills, and writes `${CLAUDE_PLUGIN_ROOT}/` as `../../`, as Antigravity's does |
| Prints a SessionStart hook's output to the model, on startup, resume and compaction, and a SubagentStart hook's to each new subagent. Matches SessionStart on its source | Prints the startup text at SessionStart, a recovery note when the source is `compact`, and the agents' text at SubagentStart |
| Drops a hook's `args` without a word. Runs a single command string, with `${PLUGIN_ROOT}` filled in | Gives each hook one command string |
| Cuts hook output to a preview past 2,500 tokens, unless `additionalContextLimit` is `0` | Sets it to `0` on each hook |
| Asks the owner to trust each hook, again whenever its script changes | Says so where it says how to install and update |
| Lets no plugin ship agents. A subagent can't be denied edits or a sandbox | Starts its builder and reviewer as plain, fresh subagents that read their agent file. The reviewer stays read-only by its text |
| Gives a fresh subagent the SubagentStart text and the project's `AGENTS.md`, not the SessionStart text | Prints `habits.md`, `contracts/standard.md`, `harness/worktree.md` and `harness/shell.md` at SubagentStart, to every subagent |
| Takes a model and an effort in `spawn_agent` only with `fork_turns: "none"` | Starts every subagent fresh, and sets only its effort |
| Gives a finished subagent another turn with `followup_task` | Uses that for a reviewer's later round, a builder's fixes, and a stream's next step |
| Can't move a session into a worktree. Its sandbox makes `.git` read-only | Starts a worktree's commands with `cd "<worktree>" && `, as Antigravity's does, and runs git commands that write outside the sandbox |
| Wakes no idle session when a background command ends, and kills one when `codex exec` exits | Has the session poll the outside reviewer within its turn, and not end it while a review runs |
| Can't start Claude Code's sandbox inside its own | Runs `claude-review` and `agy-review` outside its sandbox |
| Shows subagents in the desktop app, live, but lets the owner message only the session | Runs parallel streams as subagents, which the owner steers through the coordinator |
| Allows 6 subagents at once on the owner's setup, and at least 3 levels deep | Says how to raise the limit for more than 2 streams |
| Records the weekly limit in each session's log | Reads it there for the parallel checks |
| Sent the owner's phone no alert | Starts the decision's message with the decision, as Antigravity's does |
| Reads `.agents/plugins/marketplace.json` before `.claude-plugin/marketplace.json`. A `url` source with a `ref` installs a branch's plugin | Gets a marketplace file on `main` that points at the branch `codex` |

Codex's outside reviewer is Claude, through `claude-review`. Its own reviewer is
GPT. Its optional third reviewer is Gemini, through `agy-review`, and the owner
asks for it as "Gemini reviews".

### Codex reviews from the other harnesses

The Codex plugin needs `approvals_reviewer = "auto_review"`. With that setting, a
`codex exec` review in a read-only sandbox can approve its own write outside it.
The Antigravity spec left this to the owner's Codex settings, which can no longer
turn it off. So `steps/codex.md` passes `approvals_reviewer="user"` on each run,
which a run with no owner can't approve.

### Staying in step

| Drift | What stops it |
|---|---|
| A gap that a harness doesn't fill, or fills twice, or a fill with no gap | The build fails |
| A taken file that isn't in `common/`, or is also in `shared/` or the harness's own folder | The build fails |
| A file in `common/` that fewer than two harnesses take | `tests/test-layers.sh` |
| A word of one harness in shared text, or in another harness's plugin | `tests/test-layers.sh`, over three harnesses |
| An agent name left in Codex's text, where a form should have written a file | `tests/test-layers.sh` |
| A rule in a fill, or in one harness's file | Reviews, by the rules in `AGENTS.md` |

### The waves

| Wave | Builds | Version |
|---|---|---|
| 1 | `common/`, and Codex's plugin with all its text, its hooks and its checks. Its parallel text is written but not yet proven. Claude Code's and Antigravity's plugins are released | 0.8.0 |
| 2 | Parallel sessions proven in Codex, with the quota script and the thread limit. Gemini reviews. Codex's plugin is released | 0.9.0 |

Codex's branch is released only after wave 2. Wave 1's text names
`bin/codex-usage` and `steps/gemini.md`, which wave 2 builds.

**Wave 2, roughly:**

- `bin/codex-usage` reads the session's own log and prints the weekly limit used.
- The live run settles what wave 1's parallel text could only design: how a
  stream asks the coordinator a question, how the owner reaches the coordinator
  while it waits, how git comes to ignore a stream's worktree, which startup text
  a stream gets, and the setting that raises the subagent limit.
- `tests/scenarios.sh --harness codex --scenario parallel`, and an agent run of a
  two-stream plan in Codex.
- `codex/plugin/steps/gemini.md`, `review-check gemini`, and `agy-review` taken
  from `common/`.
- `README.md` gives Codex's install, update, hook trust, `auto_review` and thread
  limit. The push adds `codex`.

## The owner's decisions

All on 2026-12-11:

- Parity with the other two plugins, in two waves: the plugin, then parallel
  sessions.
- Claude is the outside reviewer in Codex. Gemini is the optional third.
- The builder and reviewer are plain subagents that read their agent file. No
  step installs them into `~/.codex/agents/`.
- A file that two harnesses need goes in `common/`, and each harness lists what
  it takes.
- Parallel streams are subagents, in three tiers.

## My own calls

- **`cd "<worktree>" && ` over `workdir`.** Both worked in the spikes. The prefix
  is what Antigravity uses, so the two share its fills, and
  `tests/test-git-steps.sh` can run the commands offline.
- **Gap fills that Antigravity and Codex share** come from `common/gaps/`.
- **Scripts by full path.** Codex's `harness/shell.md` says that `<plugin>` is
  `@ROOT@`, and both its hooks fill in `@ROOT@`. A Codex form writes each script
  as `<plugin>/bin/<script>`.
- **The plugin's agents by form.** In Codex, "`emce-toolbox:builder` agent"
  becomes "builder subagent (`<plugin>/agents/builder.md`)", and the same for the
  reviewer.
- **Effort only.** Codex's Subagents rule passes no model, `medium` for routine
  work and `high` for judgment work, and the reviewer gets `xhigh`. The spikes
  listed the models but not which is smaller.
- **Codex's hooks are its own,** using its `PLUGIN_ROOT`. The loop that prints
  files and fills in `@ROOT@` moves to `common/lib/startup.sh`, for Claude Code's
  hook and Codex's two.
- **`codex exec --sandbox read-only`** replaces the deprecated
  `-c sandbox_mode="read-only"` in Codex reviews.
- **`approvals_reviewer="user"`** on Codex reviews, as above. The owner didn't
  ask for it.
- **Wave 1 writes all of Codex's fills,** parallel ones too, since the build
  needs every gap filled. Wave 2 proves them, and may change them.
- **Releases.** Claude Code's and Antigravity's after wave 1, since Codex
  reviews change there. Codex's after wave 2.

## Outside facts

Checked on 2026-12-11, with Codex 0.177.1, unless the row says otherwise. "Spike
n" is a section of `docs/reports/2026-12-11-codex-spikes.md`. "Desktop n" is one of
`docs/reports/2026-12-11-codex-desktop-spike.md`.

| Fact | Source |
|---|---|
| A plugin's manifest is `.codex-plugin/plugin.json`. Codex finds `skills/` and `hooks/hooks.json` without being told | The installed bundled plugins, another of the owner's plugins, and spikes 1 to 3 |
| A plugin's `bin/` isn't on the model's path, and the model's commands get neither `PLUGIN_ROOT` nor `CLAUDE_PLUGIN_ROOT` | Spike 1 |
| A plugin's skill is listed as `<plugin>:<skill>`. A skill's `../../` path resolves from its folder. `${...}` in skill text stays as it is | Spike 2 |
| A hook's `args` is dropped without a warning. A single command string runs, with `${PLUGIN_ROOT}` filled in | Spike 3 |
| SessionStart's sources are `startup`, `resume`, `clear`, `compact` and `fork`, and its matcher matches the source. On `/compact` and on an automatic compaction, a hook with no matcher and one matching `compact` both run, and the model gets both outputs | https://learn.chatgpt.com/docs/hooks, and spike 3 |
| `additionalContextLimit` defaults to 2,500 tokens, past which the model gets a preview. `0` passes all of it | https://learn.chatgpt.com/docs/hooks, and spike 3 |
| A plugin's hooks run only once trusted. A changed script needs trust again. Trusted hooks run in `codex exec` and in the desktop app | https://learn.chatgpt.com/docs/hooks, spike 3 and desktop 1 |
| A plugin can't ship agents. Agent files in `~/.codex/agents/` work. No setting takes `apply_patch` from an agent, and an agent file can't set `sandbox_mode` | Spike 4, and https://learn.chatgpt.com/docs/agent-configuration/subagents |
| Plain subagents have the `agent_type` `default` at SubagentStart | Spike 4 |
| `spawn_agent` takes `task_name` (lowercase letters, digits and underscores), `message`, `fork_turns` (`all` by default, or `none`), `model` and `reasoning_effort`. Overrides need `fork_turns: "none"`. Efforts run `low`, `medium`, `high`, `xhigh`, `max`, `ultra`, `persistent` | Spike 5 |
| A fresh subagent gets the SubagentStart text and the project's `AGENTS.md`, not the SessionStart text | Spike 5 |
| `followup_task` gives a finished subagent another turn. `send_input` and `resume_agent` aren't offered, and `send_message` starts no turn | Spike 5 |
| Six subagents ran at once below one session, at least three levels deep. The seventh failed with `agent thread limit reached` | Spike 5 |
| `exec_command` takes `workdir`, and `apply_patch` takes full paths | Spike 6 |
| In `workspace-write`, `git commit` in a worktree fails on `.git`. Auto review approves the retry outside the sandbox. A prefix rule lets it run with no request | Spike 6 |
| `codex exec --worktree` makes a worktree on a detached HEAD under `~/.codex/worktrees`, and leaves it there | Spike 6, and desktop 2e |
| A background command that ends wakes no idle session, in the CLI or the desktop app. The next turn gets an exit notice, and `write_stdin` collects the output. `codex exec` kills its background commands when it exits | Spike 7, and desktop 2b |
| `claude-review` and `agy-review` fail inside Codex's sandbox, with `sandbox-exec: sandbox_apply: Operation not permitted`, and work outside it. Auto review approved that | Spike 8 |
| `codex execpolicy check` says which rule matches a command | Spike 8, and `codex execpolicy --help` |
| Each session's log holds `rate_limits`, and the weekly limit is the window of 10,080 minutes. A command in the sandbox can read the log while the session runs. `CODEX_THREAD_ID` names the session | Spike 9 |
| No phone alert reached the owner when a desktop session stopped to ask | Desktop 4 |
| A thread from `codex exec` didn't show in the desktop app. A subagent showed in its subagents list, live, with no way to message it | Desktop 2d and 3b |
| A marketplace entry with a `url` source and a `ref` installs the plugin at that branch's root. With both marketplace files on `main`, Codex reads `.agents/plugins/marketplace.json`. With only the Claude file, it installs Claude Code's plugin. `marketplace upgrade` and then `plugin add` refresh a plugin, with or without a new version | Spike 12 |
| `codex exec --sandbox read-only resume -o <file> <id> -` parses. `--sandbox` after `resume` is refused | Ran both, today |
| `-c` is deprecated | `codex --help` |
| With `approvals_reviewer = "auto_review"`, a `codex exec` run in a read-only sandbox wrote a file outside it. With `"user"` it couldn't | Tried on 2026-12-10, with Codex 0.175.0. `unverified` on 0.177.1: task 2.3 checks it |
| Antigravity loads no plugin from a `.agents/plugins/marketplace.json` in the project | `unverified`: task 4.1 checks it |
| The setting that raises the subagent limit | `unverified`: wave 2 settles it |

## Left to the builder

- How the build reads `takes`, and how the release finds a manifest.
- How the live checks keep the owner's installed plugin out of a Codex run, and
  put the owner's Codex setup back after it. They never copy `auth.json`.
- The names of test functions and helpers, beyond those below.
- The words of `AGENTS.md`.

## Build outline

**Size:** Larger, in two waves.

## Wave 1 outline

Status: draft

**Size:** Medium, 12 tasks.

### Shape

- **`common/` and `<harness>/takes`,** as the design says. `tools/build` owns how
  they're read and when a build fails. Group 1. Groups 2 and 3 use them.
- **`common/lib/startup.sh`:** `startup_text <root> <file>...` prints each
  readable file, with `@ROOT@` filled in with `<root>`, and a blank line after
  each. Group 2 builds it from Claude Code's `hooks/session-start`, which then
  sources it. Codex's `session-start` and `agent-start` use it in group 3.
- **`common/lib/codex-check.sh`:** `codex_check`, out of
  `shared/lib/outside-review.sh`. Claude Code's and Antigravity's `review-check`
  source it. Group 2.
- **`CODEX`,** set by the test runner: the built Codex plugin, at a path with a
  space, as `ANTIGRAVITY` is. Group 3.
- **`tests/harness-codex.sh`:** how Codex starts a session, and how to judge what
  it did, for `tests/scenarios.sh --harness codex`. Group 4.
- **New rules and their owners:** what `common/` holds and when a build fails,
  `tools/build`; that a `common/` file has two takers, and the words of three
  harnesses, `tests/test-layers.sh`; that all three plugins share a version,
  `tests/test-manifest.sh`.
- **Copied text,** each moved to `common/` in group 2: Antigravity's ten worktree
  fills and the worktree bullets of its `harness/shell.md`, and the startup loop.
- **Unwieldy files:** none.
- **Tests** of Codex's hooks give them events of their own. The live checks run
  the real Codex on the owner's account.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `tools/build` takes files from `common/` | `tools/build`, `tests/test-build.sh` |
| 1.2 | `tools/release` finds `.codex-plugin/plugin.json` | `tools/release`, `tests/test-release.sh` |
| 2.1 | Text that two harnesses share moves to `common/`, and shared text gets its new gaps. No built plugin's text changes | `shared/`, `common/`, both `takes`, both `gaps/`, `antigravity/plugin/harness/shell.md`, `antigravity/plugin/rules/AGENTS.md`, `tests/test-names.sh` |
| 2.2 | Scripts that two harnesses share move to `common/` | `common/`, both `takes`, both `plugin/bin/`, `claude-code/plugin/hooks/session-start`, `shared/lib/outside-review.sh`, the tests that run them |
| 2.3 | Codex reviews run with `--sandbox read-only` and `approvals_reviewer="user"` | `common/steps/codex.md`, `tests/stub/codex`, `tests/test-git-steps.sh` |
| 3.1 | Codex's plugin, but for its hooks. The runner builds it, and the names, manifest and review-check tests cover it | `codex/`, `tests/emce-toolbox.test.sh`, `tests/test-names.sh`, `tests/test-manifest.sh`, `tests/test-review-check.sh` |
| 3.2 | Codex's hooks | `codex/plugin/hooks/`, `tests/test-codex-hooks.sh` |
| 3.3 | The layer test covers three harnesses | `tests/test-layers.sh` |
| 3.4 | Codex's build, landing and stream commands touch only their worktree | `tests/test-git-steps.sh` |
| 4.1 | The Codex marketplace file on `main` | `.agents/plugins/marketplace.json`, `tests/test-manifest.sh` |
| 4.2 | Live checks of requests and agents in Codex | `tests/scenarios.sh`, `tests/harness-codex.sh`, `tests/judge.sh`, `tests/test-scenarios.sh` |
| 4.3 | `AGENTS.md`, and version 0.8.0 of all three plugins | `AGENTS.md`, the three manifests |

Tasks 2.1 and 2.2 are refactors: what a session reads changes only as "What
changes in the other two plugins" says. Task 2.3 is the behavior change. Group 3
needs groups 1 and 2.

### Marked risks

- **2.3, a security hole:** Codex reviews run on the owner's account. A mistake
  lets a reviewer write outside its sandbox.
- **3.4, data loss:** a Codex session sits in the main checkout while it builds
  in a worktree. A command that runs in the wrong one can stash the owner's work,
  or delete a worktree's ignored files.
- **4.2, data loss:** the live checks change the owner's Codex setup. A mistake
  leaves the owner's own plugin removed or disabled, or a test plugin installed.

### Exact values

**`tools/build`**

- Each line of `<harness>/takes` is a path under `common/`. A blank line is
  skipped. A harness with no `takes` takes nothing.
- A taken path under `gaps/` fills a gap, and any other goes into the plugin, as
  the design says. Taken Markdown outside `gaps/` gets the forms and the gaps, as
  shared Markdown does.
- New failures, each one line, with the others the build already prints:

  | Line | When |
  |---|---|
  | `fail <harness>/takes names <path>, which common/ doesn't hold` | A taken path isn't in `common/` |
  | `fail <path> is in common/ and shared/` | A taken path is also in `shared/` |
  | `fail <path> is in common/ and <harness>/plugin/` | A taken path is also in the harness's folder |
  | `fail <harness> fills {{<name>}} twice` | A gap has a fill in `<harness>/gaps/` and a taken one |

- A `{{` that starts no gap fails the build in taken Markdown too.

**`tools/release`:** a manifest is `.claude-plugin/plugin.json`, else
`.codex-plugin/plugin.json`, else `plugin.json`.

**What moves to `common/`.** Each keeps its path in the built plugin.

| From | To `common/` | Taken by |
|---|---|---|
| `shared/steps/codex.md` | `steps/codex.md` | Claude Code, Antigravity |
| `codex_check` in `shared/lib/outside-review.sh` | `lib/codex-check.sh` | Claude Code, Antigravity |
| `antigravity/plugin/bin/claude-review` | `bin/claude-review` | Antigravity, Codex |
| `claude-code/plugin/bin/agy-review` | `bin/agy-review` | Claude Code, and Codex from wave 2 |
| `antigravity/gaps/` for `agent-worktree`, `enter-worktree`, `find-worktree`, `in-worktree`, `leave-to-merge`, `leave-worktree`, `prompt-worktree`, `resume-worktree`, `return-to-worktree` and `worktrees` | `gaps/` | Antigravity, Codex |
| The first, second and last bullets of `antigravity/plugin/harness/shell.md` | `harness/worktree.md`, under `## Working in a worktree` | Antigravity, Codex |
| The loop in `claude-code/plugin/hooks/session-start` | `lib/startup.sh` | Claude Code, Codex |

Until wave 2, `common/bin/agy-review` has one taker. The test that wants two
skips it until then, and says so.

**New gaps in shared text.** Claude Code's and Antigravity's fills are today's
words, so their built text doesn't change.

| Gap | Replaces, in | Claude Code and Antigravity | Codex |
|---|---|---|---|
| `outside-review` | `{{outside}}-review`, in `steps/review.md` and `steps/parallel.md` | `agy-review`; `claude-review` | `<plugin>/bin/claude-review` |
| `reviewer-effort` | "Pass no model or effort.", for the reviewer, in `skills/build/SKILL.md` and `steps/review.md` | "Pass no model or effort." | "Pass `reasoning_effort` `"xhigh"`, and no model." |
| `told` | "You're told when each finishes.", in `steps/review.md` | The same | "Wait for your own reviewer with `wait_agent`, and poll the outside reviewer's command with `write_stdin` until it exits. Don't end your turn while either runs: nothing would wake you." |
| `third-name`, `third` | The Codex reviews row in `rules.md`, which becomes `` \| {{third-name}} reviews \| `@ROOT@/steps/{{third}}.md` \| `` | `Codex`, `codex` | `Gemini`, `gemini` |

`templates/coordination.md` wraps "`emce-toolbox:reviewer` agent" onto one line,
so that Codex's form finds it.

**What changes in the other two plugins,** and nothing else does:

- In both: `steps/codex.md`'s two commands; one line of
  `templates/coordination.md`, which wraps in another place;
  `lib/outside-review.sh`, less `codex_check`; the new `lib/codex-check.sh`, which
  `bin/review-check` sources; the version in the manifest.
- In Claude Code's: the new `lib/startup.sh`, which `hooks/session-start`
  sources. What the hook prints doesn't change.
- In Antigravity's: the new `harness/worktree.md`, which holds three bullets of
  `harness/shell.md`, and which `rules/AGENTS.md` includes after
  `../harness/shell.md`. Its startup text reads as before, under one more
  heading.

**Codex reviews,** in `common/steps/codex.md`:

```bash
{{in-worktree}}codex exec --sandbox read-only -c approvals_reviewer="user" -o "<folder>/codex-1.md" - < "<prompt>" > /dev/null 2> "<folder>/codex-1.log"
{{in-worktree}}codex exec --sandbox read-only -c approvals_reviewer="user" resume -o "<folder>/codex-<round>.md" <session id> - < "<folder>/review-<round>.md" > /dev/null 2> "<folder>/codex-<round>.log"
```

**Codex's plugin,** in `codex/plugin/` but where named:

- `.codex-plugin/plugin.json`: `name` `emce-toolbox`, the shared `version`, and
  the `description`, `author`, `homepage`, `repository`, `license` and `keywords`
  of the other two, with `keywords` `workflow`, `planning`, `code-review`,
  `claude` and `gemini`. No `skills` or `hooks` field, so Codex finds both.
- `hooks/hooks.json`, each hook with `additionalContextLimit` `0` and a timeout of
  10 seconds:

  | Event | Matcher | Command |
  |---|---|---|
  | `SessionStart` | none | `/bin/bash "${PLUGIN_ROOT}/hooks/session-start"` |
  | `SessionStart` | `compact` | `/bin/bash "${PLUGIN_ROOT}/hooks/compacted"` |
  | `SubagentStart` | none | `/bin/bash "${PLUGIN_ROOT}/hooks/agent-start"` |

- `hooks/session-start` prints `rules.md`, `harness/rules.md`,
  `harness/worktree.md`, `harness/shell.md`, `habits.md` and
  `contracts/standard.md` with `startup_text`.
- `hooks/agent-start` prints `habits.md`, `contracts/standard.md`,
  `harness/worktree.md` and `harness/shell.md` with `startup_text`, as plain text.
- `hooks/compacted` prints that the conversation was just compacted, and to read
  again the skill, steps file or prompt being followed, and the spec. When
  `build-status`, run in the event's `cwd`, prints a build, it adds: if this
  session runs the build below, load the `emce-toolbox:build` skill too. Then it
  gives what `build-status` printed. It always exits 0.
- `harness/rules.md`:

  ```markdown
  ## Subagents

  Start every subagent fresh, with `fork_turns: "none"`, and pass no model. Pass
  `reasoning_effort` `"medium"` for routine work and `"high"` for judgment work,
  unless a step says otherwise. Never `max`, `ultra` or `persistent`. To start
  the plugin's builder or
  reviewer, begin its message with `Read <its file> and follow it.`, then give
  the prompt the step names.
  ```

- `harness/shell.md`:

  ```markdown
  ## Shell commands

  - `<plugin>` is `@ROOT@`. Run the plugin's scripts by their full path there,
    since Codex doesn't put them on your path.
  - Run these outside the sandbox, with `require_escalated`: git commands that
    write, any other command that writes in `.git` or
    `~/.local/state/emce-toolbox`, `review-check` and `claude-review`.
  ```

  Wave 2 adds `agy-review` to the last bullet.

- `bin/review-check claude` runs `claude-review --check` and prints its line.
  Any other argument is `fail usage: review-check claude`.
- `takes`: `bin/claude-review`, `lib/startup.sh`, `harness/worktree.md`, and the
  ten worktree fills.

**Codex's forms,** in this order:

| Form | Becomes |
|---|---|
| `${CLAUDE_PLUGIN_ROOT}/` | `../../` |
| `` `emce-toolbox:builder` agent `` | `` builder subagent (`<plugin>/agents/builder.md`) `` |
| `` `emce-toolbox:reviewer` agent `` | `` reviewer subagent (`<plugin>/agents/reviewer.md`) `` |
| `review-prep` | `<plugin>/bin/review-prep` |
| `review-check` | `<plugin>/bin/review-check` |
| `build-status` | `<plugin>/bin/build-status` |

**Codex's own fills.** The worktree fills come from `common/`, and the new gaps
are above.

| Gap | Codex's fill says |
|---|---|
| `archive` | To archive it, close it with `close_agent`, then run `git -C "<main checkout>" worktree remove "<worktree>"` and `git -C "<main checkout>" branch -d "<branch>"`, never forcing either. Archive it only if |
| `before-start`, `builder-settings`, `reviewer-settings`, `report`, `start-check`, `start-more` | Nothing |
| `edit-tool` | `apply_patch` |
| `in-background` | as a background command, outside the sandbox |
| `message` | `followup_task` |
| `notify-check` | The owner says that Codex alerts their phone |
| `notify` | Start your next message to the owner with the decision. |
| `outside`, `outside-name`, `own-name` | `claude`, Claude, GPT |
| `own-id` | Your session id is what `printenv CODEX_THREAD_ID` prints. |
| `quota-check` | `<plugin>/bin/codex-usage` shows under 80% of the weekly limit used |
| `quota` | `<plugin>/bin/codex-usage` |
| `sandboxes` | Claude Code or Antigravity |
| `start-tool`, `start-prompt` | `spawn_agent`; `message` |
| `start-settings` | `` \| `task_name` \| `stream_` and the stream's name, in lowercase letters, digits and underscores \| `` and `` \| `fork_turns` \| `"none"` \| `` |
| `stream-branch` | A space, then: Every stream, the spare too, first makes its own worktree from the main checkout, with `git worktree add ".worktrees/wave-<n>-<stream>" -b "wave-<n>-<stream>" main`, and works only there. |
| `woken` | **While any stream is busy,** keep waiting with `wait_agent`: nothing else wakes you. Each time a wait ends, |

**Who gets what:** `harness/worktree.md` reaches every session and subagent in
Antigravity and Codex. `AGENTS.md` says so.

**The test runner** builds `CODEX` beside `PLUGIN` and `ANTIGRAVITY`. Every test
that covers both of those covers Codex's too, where Codex has the file.

**`tests/test-names.sh`** reads Codex's paths after `@ROOT@/` in its rules, after
`../../` in its skills, and after `<plugin>/` anywhere. Until wave 2, the only
files Codex's text may name and not hold are `bin/codex-usage` and
`steps/gemini.md`.

**`tests/test-layers.sh`**

- Codex's products: `Codex`, `codex` and `GPT`. Its words: `spawn_agent`,
  `followup_task`, `wait_agent`, `close_agent`, `fork_turns`, `reasoning_effort`,
  `apply_patch`, `write_stdin`, `require_escalated`, `CODEX_THREAD_ID`,
  `codex-usage`, `additionalContextLimit` and `<plugin>`.
- A word may belong to more than one harness. `PLUGIN_ROOT` and `claude-review`
  are Antigravity's and Codex's. A plugin fails for a word only when no list it's
  on is its own.
- Codex's plugin names neither `emce-toolbox:builder` nor `emce-toolbox:reviewer`.
- `@ROOT@` resolves in Codex's `harness/shell.md` too.
- Each file in `common/` but `bin/agy-review` is taken by at least two harnesses.

**`.agents/plugins/marketplace.json`,** on `main`:

```json
{
  "name": "emce-toolbox",
  "interface": {"displayName": "emce-toolbox"},
  "plugins": [
    {
      "name": "emce-toolbox",
      "source": {"source": "url", "url": "https://github.com/mchambliss/emce-toolbox.git", "ref": "codex"},
      "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
      "category": "Developer Tools"
    }
  ]
}
```

**The live checks** in Codex:

- `tests/scenarios.sh --harness codex` runs a request as `codex exec --json`, in
  its own copy of the sample project, with the built plugin installed from a
  local marketplace, and its hooks run without saved trust through
  `--dangerously-bypass-hook-trust`.
- The first skill or steps file of the plugin that a session reads is its
  verdict, and ends it, as in Antigravity. It reads them with commands, so the
  judge reads the paths in the `command_execution` events.
- It runs every request but `dive-in`, whose commits need the owner's approval,
  and `parallel`, which waits for wave 2. The request for a Gemini review becomes
  one for an outside review, as in Antigravity.
- `agents` asks a builder and a reviewer, each started as the build skill says,
  which headings of the startup text they have.

**Version:** `0.8.0`, in all three manifests. Codex's starts there.

### Checks

| Requirement | Check |
|---|---|
| What `common/` and `takes` make, and each new failure | `tests/test-build.sh` |
| The release finds Codex's manifest | `tests/test-release.sh` |
| Claude Code's and Antigravity's plugins change only as listed | An agent run after group 2, and again at the end: `diff -r` against both plugins built from the wave's base. They differ only as "What changes in the other two plugins" says |
| Codex reviews keep their sandbox | `tests/test-git-steps.sh` for the commands. An agent run with the owner's `auto_review` setting: a review asked to write a file outside its sandbox can't, first or resumed |
| Every path, script and skill each plugin's text names is there | `tests/test-names.sh` |
| All three plugins share a name and version | `tests/test-manifest.sh` |
| Codex's hooks print what they should, and fail quietly | `tests/test-codex-hooks.sh` |
| No plugin names another harness's words, and no agent name is left in Codex's | `tests/test-layers.sh` |
| Codex's commands touch only their worktree | `tests/test-git-steps.sh`, from the main checkout, with the owner's uncommitted file there and an ignored file in the worktree |
| Codex's plugin installs, its skills are listed as `emce-toolbox:<skill>`, and requests start the right one | `tests/scenarios.sh --harness codex`, run once by this build |
| A builder and a reviewer in Codex get their text | `tests/scenarios.sh --harness codex --scenario agents`, run once by this build |
| The live checks leave the owner's Codex setup as it was | An agent run: `~/.codex/config.toml`, `~/.codex/rules` and `codex plugin list` compare equal before and after |
| Antigravity loads nothing from the new marketplace file | An agent run: an `agy` session in this repository lists no plugin from it |
| Claude Code and Antigravity still work | `tests/scenarios.sh --scenario agents` and `--scenario compaction`, and `tests/scenarios.sh --harness antigravity --scenario agents`, each run once by this build |
| Nothing else broke | The offline tests, on macOS and on Linux |

**Finished** means every task is committed, the checks above pass, and all three
versions are 0.8.0.

**Hand checks, for the owner,** once wave 1 is merged:

- Run `tools/release claude-code` and `tools/release antigravity`, and push
  `main` with both. Update both plugins. Each shows 0.8.0.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A taken file missing, also in `shared/`, or also in the harness's folder | In `tests/test-build.sh`: one `fail` line each, and nothing built |
| A gap filled in `<harness>/gaps/` and from `common/` | In `tests/test-build.sh`: refused |
| A taken Markdown file with a form and a gap | In `tests/test-build.sh`: both written, as in shared text |
| A form's words split across two lines | In `tests/test-layers.sh`: an agent name left in Codex's plugin fails |
| A plugin path with a space or an `&` | In `tests/test-codex-hooks.sh`: `@ROOT@` is filled with the path as it is |
| A startup file missing | In `tests/test-codex-hooks.sh`: the rest print |
| A compaction event with no `cwd`, or one outside git | In `tests/test-codex-hooks.sh`: the note without a build, and exit 0 |
| A stream archived with work not merged | In `tests/test-git-steps.sh`: by Codex's text, `worktree remove` or `branch -d` refuses, and the work stays |
| A Codex review resumed | In `tests/test-git-steps.sh`: the stub `codex` gets `--sandbox read-only` and `approvals_reviewer="user"` before `resume` |
