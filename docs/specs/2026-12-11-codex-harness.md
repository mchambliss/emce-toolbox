# Codex as a third harness

Status: approved 2026-12-11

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
7. **The skills keep their guidance.** Past the harness's own tools, paths,
   settings and commands, every skill keeps its triggers, decisions, workflow,
   approval gates, review requirements and completion conditions.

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
- No pushed branch holds a file under `docs/`. History may keep them, as the
  pre-push hook says.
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
| P1 | Subagents in three tiers: coordinator, stream, then the stream's builder and reviewer | Picked first, then dropped by the owner for P3: a subagent misses the startup text, shares one limit of 6 with every stream, and can't be steered |
| P2 | Top-level threads started with `codex exec --worktree` | Dropped: the threads didn't show in the desktop app, and nothing wakes the coordinator when one ends |
| P3 | Desktop chats, made with the app's `create_thread`, each with its own builder and reviewer subagents | Picked by the owner for wave 2, after the Desktop spikes |

For approvals outside Codex's sandbox:

| | Approach | Verdict |
|---|---|---|
| R1 | Auto-review, helped by the owner's grants in prose | Dropped: a model judges each request, and identical ones went through once in three |
| R2 | Plain commands, with `workdir`, that a narrow rule set the owner installs lets run | Picked by the owner |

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

Codex needs each of these but Codex reviews: `agy-review` from wave 2, the rest
from wave 1.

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
  test says so. So a file moves to `common/` only once its second harness needs
  it.

### Codex

Each row is a fact of Codex, and what its plugin does about it. The spikes are in
`docs/reports/2026-12-11-codex-spikes.md` and
`docs/reports/2026-12-11-codex-desktop-spike.md`.

| Codex | So its plugin |
|---|---|
| Reads a root `plugin.json` in the Agent Plugins schema, and `skills/`. Finds the hooks from that manifest only where `extensions.com.openai.hooks` names them | Has those, and names `./hooks/hooks.json` there |
| Puts no plugin's `bin/` on the model's path, and gives the model's commands no plugin variable | Its startup text says what `<plugin>` is, and its text runs each script as `"<plugin>/bin/<script>"` |
| Names a plugin's skills `<plugin>:<skill>`, and resolves a skill's relative paths from its folder | Keeps `emce-toolbox:` for skills, and writes `${CLAUDE_PLUGIN_ROOT}/` as `../../`, as Antigravity's does |
| Prints a SessionStart hook's output to the model, on startup, resume and compaction, and a SubagentStart hook's to each new subagent. Matches SessionStart on its source | Prints the startup text at SessionStart, a recovery note when the source is `compact`, and the agents' text at SubagentStart |
| Drops a hook's `args` without a word. Runs a single command string, with `${PLUGIN_ROOT}` filled in | Gives each hook one command string. Its scripts find the plugin from their own path |
| Cuts hook output to a preview past 2,500 tokens, unless `additionalContextLimit` is `0` | Sets it to `0` on each hook, and keeps its startup text within a budget that a test enforces |
| Asks the owner to trust each hook, again whenever its script changes | Says so where it says how to install and update. Its live checks trust only the built plugin's hooks, and take that trust back after |
| Makes a desktop worktree on a detached HEAD, under `~/.codex/worktrees` | Gives a build started in a worktree with no branch a branch of its own, by a shared rule |
| Lets no plugin ship agents. A subagent can't be denied edits or a sandbox | Starts its builder and reviewer as plain, fresh subagents that read their agent file. The reviewer stays read-only by its text |
| Gives a fresh subagent the SubagentStart text and the project's `AGENTS.md`, not the SessionStart text | Prints `habits.md`, `contracts/standard.md`, `harness/worktree.md` and `harness/shell.md` at SubagentStart, to every subagent |
| Takes a model and an effort in `spawn_agent` only with `fork_turns: "none"` | Starts every subagent fresh, and sets only its effort |
| Gives a finished subagent another turn with `followup_task`. Has no tool to close one, and a finished one doesn't count against the limit | Uses `followup_task` for a reviewer's later round, a builder's fixes, and a stream's next step. Closes nothing |
| Can't move a session into a worktree. Its sandbox makes `.git` read-only | Starts a worktree's commands with `cd "<worktree>" && `, as Antigravity's does, and runs git commands that write outside the sandbox |
| Wakes no idle session when a subagent or a background command ends, and kills a background command when `codex exec` exits | Has the session wait within its turn: `wait_agent` for subagents, `write_stdin` for commands |
| Can't start Claude Code's sandbox inside its own | Runs `claude-review`, and from wave 2 `agy-review`, outside its sandbox |
| Shows subagents in the desktop app, live, but lets the owner message only the session | Runs parallel streams as subagents, which the owner steers through the coordinator |
| Allows 6 subagents at once on the owner's setup, set by `agents.max_concurrent_threads_per_session` | From wave 2, says how to raise it for more than 2 streams |
| Reports the weekly limit through its app server's `account/rateLimits/read` | From wave 2, asks it there for the parallel checks |
| Sent the owner's phone no alert | Starts the decision's message with the decision, as Antigravity's does |
| Adds a git repository's marketplace at a branch, with `--ref`, from that branch's `.agents/plugins/marketplace.json`. Without `--ref`, reads `main`, where it would take `.claude-plugin/marketplace.json` and install Claude Code's plugin | From wave 2, its branch `codex` is its own marketplace, and the install names the branch. `main` holds no file of Codex's |

Codex's outside reviewer is Claude, through `claude-review`. Its own reviewer is
GPT. Its optional third reviewer is Gemini, through `agy-review`, and the owner
asks for it as "Gemini reviews".

### A build in a worktree with no branch

Claude Code's desktop app gives a worktree a branch. Codex's makes one on a
detached HEAD, from a starting branch the owner picks, so a build that starts
there has no base branch to write in its ledger. The main checkout's branch is no
guide: the owner may have started from another, and the landing would then merge
that branch's commits too.

The build skill gets a rule: in a worktree with no branch, the build finds the
branch it started from before it builds.

1. `{{in-worktree}}git for-each-ref --points-at HEAD --format='%(refname:short)' refs/heads/`
   lists the local branches at the worktree's commit.
2. With exactly one, that is its `Base:`. With none or several, it asks the owner
   which branch it started from.
3. Then it makes its branch there, with `{{in-worktree}}git switch -c "<name>"`,
   and its `Worktree:` is `already here`.

Any harness's session can start a build in a worktree with no branch, so the rule
is shared, though it seldom applies outside Codex.

### Codex reviews from the other harnesses

The owner's Codex settings let a `codex exec` review in a read-only sandbox write
outside it, two ways. `approvals_reviewer = "auto_review"`, which the Codex plugin
needs, approves the review's own request to leave the sandbox. And a rule in
`~/.codex/rules/` that allows a command, such as the owner's `git -c`, runs it
outside the sandbox with no request. The Antigravity spec left the first to the
owner's settings, which can no longer turn it off. So `steps/codex.md` passes
`-c approvals_reviewer="user"` and `--ignore-rules` on each run.

### Staying in step

| Drift | What stops it |
|---|---|
| A gap that a harness doesn't fill, or fills twice, or a fill with no gap | The build fails |
| A taken file that isn't in `common/`, or is also in `shared/` or the harness's own folder | The build fails |
| A file in `common/` that fewer than two harnesses take | `tests/test-layers.sh` |
| A word of one harness in shared text, or in another harness's plugin | `tests/test-layers.sh`, over three harnesses |
| An agent name left in Codex's text, where a form should have written a file | `tests/test-layers.sh` |
| Codex's startup text growing past its budget | `test_startup_text_budget` |
| A rule in a fill, or in one harness's file | Reviews, by the rules in `AGENTS.md` |

### The waves

| Wave | Builds | Version |
|---|---|---|
| 1 | `common/`, and Codex's plugin with all its text, its hooks and its checks. Its parallel text is written but not yet proven. Claude Code's and Antigravity's plugins are released | 0.8.0 |
| 2 | Approvals by rule: Codex's commands become plain, with `workdir`, and a narrow rule set lets them run. Parallel streams as Desktop chats. Gemini reviews. The marketplace file. Codex's plugin is released | 0.9.0 |

Codex's branch is released only after wave 2. Wave 1's text names
`bin/codex-usage` and `steps/gemini.md`. Wave 2 builds `steps/gemini.md`, and
drops `bin/codex-usage` for the app's `get_usage_limits`.

### Wave 2: approvals by rule

In wave 1's live checks, Codex's auto-review refused the outside review twice, and
in the Desktop spikes it refused branch creation in two builds of three. It is a
model judging who authorized what. A prefix rule in `~/.codex/rules/` decides
instead, and runs the command outside the sandbox, but only when the command is
plain: with an allow rule for `git commit`, a `git commit` run with `workdir` set
to a worktree committed, and `cd "<worktree>" && git commit` was still refused.

- **Plain commands.** In Codex's text, a command that belongs in another folder
  runs with `workdir` set to it: no `cd … &&`, no `git -C`, no environment
  prefix, and no `&&` between two commands that write. Codex's
  `harness/shell.md` says so. The shared text names the folder where a command
  runs, with "in the main checkout" or the worktree it's in. A Codex form drops
  `-C "<main checkout>"` from the commands it writes that way.
- **A narrow rule set,** which the owner installs once: exactly the git commands
  the plugin writes with, and the plugin's three scripts that run outside the
  sandbox. `bin/codex-rules` prints it, with this install's paths.
- **A fixed path.** The installed plugin's folder holds its version. Codex's
  startup hook keeps `$PLUGIN_DATA/current` linked to the installed plugin, and
  fills in `@ROOT@` with that link, so `<plugin>` and the rules name a path that
  stays the same across updates.
- **A check.** Codex's `review-check` asks `codex execpolicy check` whether the
  owner's rules let each of the plugin's commands run, and fails with the fix
  when one doesn't. It is Codex's version of Claude Code's check of its auto mode
  rules.

Auto-review is left to judge only what no rule covers.

### Wave 2: parallel streams as Desktop chats

The owner's proposal, `docs/specs/2026-12-11-codex-parallel-sessions.md`, and its
evidence, with the Desktop spikes in
`docs/reports/2026-12-11-codex-desktop-spikes-2.md`, give the design. Codex's
fills map Claude Code's session tools onto the app's chat tools:

| Claude Code | Codex Desktop |
|---|---|
| `start_session`, in a worktree | `create_thread`, with a worktree environment from `main` |
| `SendMessage` to a stream | `send_message_to_thread` |
| A stream's `SendMessage` to the coordinator | The stream ends its turn with its question. The coordinator reads it with `read_thread` |
| The app wakes the coordinator | The coordinator waits with `wait_threads`, and keeps its turn |
| `get_usage` | `get_usage_limits` |
| `archive_session` | `set_thread_archived`, after the status check. The app then removes the worktree, but not the branch |
| `get_session` with `"self"` | `CODEX_THREAD_ID` |

- A stream's worktree starts on a detached HEAD. Like Antigravity's, a stream
  first runs `git switch -c "wave-<n>-<stream>"`, and the coordinator records the
  branch git reports.
- The coordinator asks the owner, at kickoff, for leave to create the wave's chats
  and send them assignments, decisions and follow-ups until the pause. The app's
  messaging needs that grant from the owner's own message.
- Lock files go under `/tmp/emce-toolbox/`, where a sandboxed chat may write,
  instead of `~/.local/state/emce-toolbox/`.
- Parallel sessions stay opt-in, as in the other harnesses, and run only in the
  Codex desktop app. In the CLI the start check fails, and says so.

## The owner's decisions

All on 2026-12-11:

- Parity with the other two plugins, in two waves: the plugin, then parallel
  sessions.
- Claude is the outside reviewer in Codex. Gemini is the optional third.
- The builder and reviewer are plain subagents that read their agent file. No
  step installs them into `~/.codex/agents/`.
- A file that two harnesses need goes in `common/`, and each harness lists what
  it takes.
- Parallel streams are subagents, in three tiers. Later the same day, after the
  Desktop spikes: streams are Desktop chats instead (P3), each with its own
  builder and reviewer subagents.
- Codex's commands that write outside the sandbox become plain, with `workdir`,
  so that rules can let them run (R2). The rule set is narrow: the git commands
  the plugin writes with, and its scripts.
- Codex's parallel sessions ship after one live two-stream run in the desktop
  app, not after the proposal's repeated release gates.
- Codex's startup text may be larger than Claude Code's: its budget is 7,700
  characters, since it adds the worktree rules, the plugin path and the rule on
  planning parallel specs.
- The fix to Codex reviews ships with wave 1, not ahead of it.
- Codex's marketplace file sits on the branch `codex`, not on `main`, and the
  install names the branch. So neither Antigravity nor a change in the order in
  which Codex reads marketplace files can bring the wrong plugin in.

## My own calls

- **`cd "<worktree>" && ` over `workdir`.** Both worked in the spikes. The prefix
  is what Antigravity uses, so the two share its fills, and
  `tests/test-git-steps.sh` can run the commands offline.
- **Gap fills that Antigravity and Codex share** come from `common/gaps/`.
- **Scripts by full path.** Codex's `harness/shell.md` says that `<plugin>` is
  `@ROOT@`, and both its hooks fill in `@ROOT@`. A Codex form writes each script
  as `"<plugin>/bin/<script>"`, quoted for a path with a space.
- **The plugin's agents by form.** In Codex, "`emce-toolbox:builder` agent"
  becomes "builder subagent (`<plugin>/agents/builder.md`)", and the same for the
  reviewer.
- **Effort only.** Codex's Subagents rule passes no model, `medium` for routine
  work, `high` for judgment work and `xhigh` for the plugin's reviewer. The
  spikes listed the models but not which is smaller.
- **Codex's hooks are its own,** and find the plugin from their own path. The
  loop that prints files and fills in `@ROOT@` moves to `common/lib/startup.sh`,
  for Claude Code's hook and Codex's two.
- **A root `plugin.json`,** in the Agent Plugins schema that OpenAI's docs now
  prefer, with the hooks named under `extensions.com.openai`. `tools/release`
  already reads it, as it does Antigravity's.
- **The shared rule for a worktree with no branch,** above. It changes the build
  skill in every plugin.
- **`codex exec --sandbox read-only`** replaces the deprecated
  `-c sandbox_mode="read-only"` in Codex reviews.
- **`-c approvals_reviewer="user"` and `--ignore-rules`** on Codex reviews, as
  above. The owner didn't ask for them.
- **Wave 1 writes all of Codex's fills,** parallel ones too, since the build
  needs every gap filled. Wave 2 proves them, and may change them.
- **Releases.** Claude Code's and Antigravity's after wave 1, since Codex
  reviews change there. Codex's after wave 2.

## Outside facts

Checked on 2026-12-11, with Codex 0.177.1. "Spike n" is a section of
`docs/reports/2026-12-11-codex-spikes.md`. "Desktop n" is one of
`docs/reports/2026-12-11-codex-desktop-spike.md`. "Ran it" means a throwaway
`codex exec` in a scratch repository, today.

| Fact | Source |
|---|---|
| With `.codex-plugin/plugin.json`, Codex finds `skills/` and `hooks/hooks.json` without being told | The installed bundled plugins, another of the owner's plugins, and spikes 1 to 3 |
| New plugins should use a root `plugin.json` in the Agent Plugins schema. `.codex-plugin/plugin.json` remains supported as a fallback | https://developers.openai.com/plugins/build/plugins.md |
| With a root `plugin.json`, Codex lists the plugin's skills, and lists its hooks only when `extensions.com.openai.hooks` names `./hooks/hooks.json`. That holds for the standalone CLI and for the one inside the desktop app | Codex's review of this spec, `docs/specs/2026-12-11-codex-harness-review.md`, by `skills/list` and `hooks/list` through `codex app-server`. Running those hooks: task 5.1 |
| A plugin's `bin/` isn't on the model's path, and the model's commands get neither `PLUGIN_ROOT` nor `CLAUDE_PLUGIN_ROOT` | Spike 1 |
| A plugin's skill is listed as `<plugin>:<skill>`. A skill's `../../` path resolves from its folder. `${...}` in skill text stays as it is | Spike 2 |
| A hook's `args` is dropped without a warning. A single command string runs, with `${PLUGIN_ROOT}` filled in | Spike 3 |
| SessionStart's sources are `startup`, `resume`, `clear`, `compact` and `fork`, and its matcher matches the source. On `/compact` and on an automatic compaction, a hook with no matcher and one matching `compact` both run, and the model gets both outputs | https://learn.chatgpt.com/docs/hooks, and spike 3 |
| `additionalContextLimit` defaults to 2,500 tokens, past which the model gets a preview. `0` passes all of it | https://learn.chatgpt.com/docs/hooks, and spike 3 |
| A plugin's hooks run only once trusted. A changed script needs trust again. Trusted hooks run in `codex exec` and in the desktop app | https://learn.chatgpt.com/docs/hooks, spike 3 and desktop 1 |
| `codex exec` has `--ignore-rules` and `--ephemeral` | `codex exec --help` |
| `--dangerously-bypass-hook-trust` runs every enabled hook for the run, the owner's unreviewed ones too | https://learn.chatgpt.com/docs/hooks#review-and-trust-hooks |
| `hooks/list`, through `codex app-server`, gives each hook's hash. Trust is that hash, kept under `[hooks.state]` in `~/.codex/config.toml`. A hook trusted that way runs in `codex exec` | Spike 3 |
| The desktop app makes a worktree on a detached HEAD, under `$CODEX_HOME/worktrees` | https://learn.chatgpt.com/docs/environments/git-worktrees, and spike 6 |
| `codex app-server` answers `account/rateLimits/read` with each window's length in minutes | Spike 9, and https://learn.chatgpt.com/docs/app-server |
| The pre-push hook refuses a branch that holds a file under `docs/`, and lets history keep them | `.git/hooks/pre-push` |
| A plugin can't ship agents. Agent files in `~/.codex/agents/` work. No setting takes `apply_patch` from an agent, and an agent file can't set `sandbox_mode` | Spike 4, and https://learn.chatgpt.com/docs/agent-configuration/subagents |
| A fresh subagent gets a SubagentStart hook's plain output, and the project's `AGENTS.md`, not the SessionStart text. Plain subagents have the `agent_type` `default` | Spikes 4 and 5 |
| `spawn_agent` takes `task_name` (lowercase letters, digits and underscores), `message`, `fork_turns` (`all` by default, or `none`), `model` and `reasoning_effort`. Overrides need `fork_turns: "none"`. Efforts run `low`, `medium`, `high`, `xhigh`, `max`, `ultra`, `persistent` | Spike 5 |
| The subagent tools are `spawn_agent`, `wait_agent`, `followup_task`, `send_message`, `interrupt_agent`, `list_agents` and `list_agent_models`. There is no `close_agent` | Spike 5, and ran it |
| `followup_task` gives a finished subagent another turn. `send_message` starts none | Spike 5 |
| Six subagents ran at once, at least three levels deep. The seventh at once failed with `agent thread limit reached`. Eight in turn, each finished before the next, all ran | Spike 5, and ran it |
| The limit is `agents.max_concurrent_threads_per_session`, 6 in the owner's config. `agents.max_threads` is an older name for it | https://learn.chatgpt.com/docs/agent-configuration/subagents, and `~/.codex/config.toml` |
| `exec_command` takes `workdir`, and `apply_patch` takes full paths | Spike 6 |
| In `workspace-write`, `git commit` in a worktree fails on `.git`. Auto review approves the retry outside the sandbox. A prefix rule lets it run with no request | Spike 6 |
| `codex exec --worktree` makes a worktree on a detached HEAD under `~/.codex/worktrees`, and leaves it there | Spike 6, and desktop 2e |
| A background command that ends wakes no idle session, in the CLI or the desktop app. The next turn gets an exit notice, and `write_stdin` collects the output. `codex exec` kills its background commands when it exits | Spike 7, and desktop 2b |
| `claude-review` and `agy-review` fail inside Codex's sandbox, with `sandbox-exec: sandbox_apply: Operation not permitted`, and work outside it. Auto review approved that | Spike 8 |
| Each session's log holds `rate_limits`, and the weekly limit is the window of 10,080 minutes. A command in the sandbox can read the log while the session runs. `CODEX_THREAD_ID` names the session | Spike 9 |
| No phone alert reached the owner when a desktop session stopped to ask | Desktop 4 |
| A thread from `codex exec` didn't show in the desktop app. A subagent showed in its subagents list, live, with no way to message it | Desktop 2d and 3b |
| `codex plugin marketplace add <repository> --ref codex` reads the branch's `.agents/plugins/marketplace.json`, and a `local` source at `./` installs the plugin at the branch's root. Without `--ref`, with only the Claude file on `main`, Codex installs Claude Code's plugin. With both files on `main`, it reads `.agents/plugins/marketplace.json`, an order its docs don't promise. `marketplace upgrade`, then `plugin add`, refresh a plugin at its branch, with or without a new version | Spike 12 |
| A marketplace entry needs `policy.installation`, `policy.authentication` and `category` | https://developers.openai.com/codex/plugins/build |
| `codex exec --json` prints `item.started` and `item.completed` events. A command is an item of type `command_execution`, with `command`, `aggregated_output`, `exit_code` and `status` | Ran it |
| `codex exec --sandbox read-only resume -o <file> <id> -` parses. `--sandbox` after `resume` is refused | Ran both |
| In a read-only `codex exec` with the owner's settings, a request to write a file outside the sandbox was approved, and the file was written. With `-c approvals_reviewer="user"`, it wasn't | Ran it |
| With `-c approvals_reviewer="user"`, the owner's `git -c` allow rule still let a read-only run create a git tag. With `--ignore-rules` too, it didn't | Ran it |
| `-c` is deprecated | `codex --help` |
| In a project with `.agents/plugins/marketplace.json` beside a workspace plugin, an Antigravity 1.5.29 session loaded the plugin, nothing from the file, and gave no warning. `agy plugin list` shows no workspace plugin | Ran `agy -p` in a scratch repository, today |
| In a worktree on a detached HEAD, `git for-each-ref --points-at HEAD --format='%(refname:short)' refs/heads/` lists only the local branches at its commit: one, several, or none once it has moved on. `git branch --points-at HEAD` adds a line for the detached HEAD | Ran both, today |
| In a live build, auto-review refused `claude-review`, as sending the repository's spec and diff to an outside destination the owner hadn't authorized | Wave 1's agent run of "A build runs in Codex" |
| With an allow rule for `git commit`, from a session in the repository, `git commit` with `workdir` set to a worktree committed. `cd "<worktree>" && git commit` failed on `index.lock` with `Operation not permitted` | Ran both, today, with a temporary rule in `~/.codex/rules/` |
| `codex execpolicy check` matches a rule to a plain command only. Given `bash -lc '<command>'`, it matches none, even for one plain command | Ran it, today |
| In Desktop, the plugin's skills and startup text reached a Local chat, a worktree chat from `create_thread` and a worktree chat the owner opened. Fresh subagents got the four agents' headings | Desktop spikes 2, section 1 |
| A Desktop chat started by `create_thread` ran the build skill, and started a builder at `medium` and a reviewer at `xhigh`, on the plugin's text alone, in 4 of 4 builds. None refused because another chat started it | Desktop spikes 2, section 2 |
| Auto-review in a chat that `create_thread` started judged against the starting chat's history, and refused branch creation in 2 builds of 3 | Desktop spikes 2, section 2 |
| `claude-review` ran when the owner's first message granted sending the spec and diff to Claude, or when a rule named its installed path. The app offers no button to approve a refused command | Desktop spikes 2, section 3 |
| `create_thread` takes `"environment": {"type": "worktree", "startingState": {"type": "branch", "branchName": "main"}}` and returns a pending id. `wait_threads` resolves one pending id at a time; two at once gave `targets: Invalid input`. It returns completions by thread and turn, with a cursor that reuse leaves unchanged. `read_thread`, `list_threads`, `send_message_to_thread`, `set_thread_archived` and `get_usage_limits` work from the coordinator's chat | `docs/specs/2026-12-11-codex-parallel-sessions-evidence.md`, sections 1 to 3 and 7, and Desktop spikes 2 |
| `send_message_to_thread` needs the owner's explicit permission, and a request from another chat doesn't count. Under one grant, the coordinator sent every follow-up | The evidence, section 2 |
| A worktree chat starts on a detached HEAD under `~/.codex/worktrees`. About a minute after `set_thread_archived`, the app removes the worktree, dirty or not. It keeps tracked edits in a commit under `refs/codex/snapshots/`, but not ignored files. A branch survives | Desktop spikes 2, section 4 |
| The app's chat tools aren't in OpenAI's docs. Issues report the ones that act missing from some Desktop builds and contexts | [openai/codex#30233](https://github.com/openai/codex/issues/30233), [#40852](https://github.com/openai/codex/issues/40852), [#26907](https://github.com/openai/codex/issues/26907) |
| A hook can keep a link at `$PLUGIN_DATA/current` to the installed plugin, and `$PLUGIN_DATA` is the same folder across versions | `unverified`: task 1.1 checks it first. If not, the rules name the installed path, and `review-check` says to run `bin/codex-rules` again after each update |
| A Desktop chat's sandbox may write under `/tmp` | `unverified`: the live run checks it. If not, a lock command needs approval |

## Left to the builder

- How the build reads `takes`.
- How the live checks keep the owner's installed plugin out of a Codex run. They
  never copy `auth.json`.
- The names of test functions and helpers, beyond those below.
- The words of `AGENTS.md`.

## Build outline

**Size:** Larger, in two waves.

## Wave 1 outline

Status: approved 2026-12-11

**Size:** Medium, 11 tasks.

### Shape

- **`common/` and `<harness>/takes`,** as the design says. `tools/build` owns how
  they're read and when a build fails. Group 1. Groups 2 and 4 use them.
- **`common/lib/startup.sh`:** `startup_text <root> <file>...` prints each
  readable file under `<root>`, with `@ROOT@` filled in with `<root>`, and a blank
  line after each. Group 2 builds it from Claude Code's `hooks/session-start`,
  which then sources it. Codex's `session-start` and `agent-start` use it in
  group 4.
- **`common/lib/codex-check.sh`:** `codex_check`, out of
  `shared/lib/outside-review.sh`. Claude Code's and Antigravity's `review-check`
  source it. Group 2.
- **`CODEX`,** set by the test runner: the built Codex plugin, at a path with a
  space, as `ANTIGRAVITY` is. Group 4.
- **`tests/harness-codex.sh`:** how Codex starts a session, and how to judge what
  it did, for `tests/scenarios.sh --harness codex`. Group 5.
- **`harness_done`,** a new function each `tests/harness-<harness>.sh` defines,
  which `tests/scenarios.sh` calls once as it exits, however it exits. It does
  nothing in Claude Code and Antigravity. In Codex it takes back what the run
  added, and only that. Group 5.
- **New rules and their owners:** what `common/` holds and when a build fails,
  `tools/build`; that a `common/` file has two takers, and the words of three
  harnesses, `tests/test-layers.sh`; that all three plugins share a version,
  `tests/test-manifest.sh`; Codex's startup budget, `test_startup_text_budget`.
- **Copied text,** each moved to `common/` in group 2: Antigravity's ten worktree
  fills and the worktree bullets of its `harness/shell.md`, and the startup loop.
- **Unwieldy files:** none.
- **Tests** of Codex's hooks give them events of their own. The live checks run
  the real Codex on the owner's account.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `tools/build` takes files from `common/` | `tools/build`, `tests/test-build.sh` |
| 2.1 | Text that two harnesses share moves to `common/`. Shared text gets its new gaps, and `templates/coordination.md` its worktree prefixes and its rewrapped line. Antigravity's subagents follow the new heading | `shared/`, `common/`, both `takes`, both `gaps/`, `antigravity/plugin/harness/shell.md`, `antigravity/plugin/rules/AGENTS.md`, `AGENTS.md`'s "Who gets what", `tests/test-names.sh`, `tests/test-git-steps.sh` for Antigravity's stream commands, `tests/harness-antigravity.sh`, `tests/test-scenarios.sh` |
| 2.2 | Scripts that two harnesses share move to `common/` | `common/`, both `takes`, both `plugin/bin/`, `claude-code/plugin/hooks/session-start`, `shared/lib/outside-review.sh`, the tests that run them |
| 2.3 | A build started in a worktree with no branch finds the branch it started from, or asks the owner, then makes its own | `shared/skills/build/SKILL.md`, `tests/test-git-steps.sh` |
| 3.1 | Codex reviews run with `--sandbox read-only`, `-c approvals_reviewer="user"` and `--ignore-rules` | `common/steps/codex.md`, `tests/stub/codex`, `tests/test-git-steps.sh` |
| 4.1 | Codex's plugin, but for its hooks. The runner builds it, and the names, commands, manifest, release and review-check tests cover it | `codex/`, `tests/emce-toolbox.test.sh`, `tests/test-names.sh`, `tests/test-commands.sh`, `tests/test-manifest.sh`, `tests/test-release.sh`, `tests/test-review-check.sh` |
| 4.2 | Codex's hooks, and its startup budget | `codex/plugin/hooks/`, `tests/test-codex-hooks.sh`, `tests/test-hooks.sh` |
| 4.3 | The layer test covers three harnesses | `tests/test-layers.sh` |
| 4.4 | Codex's build, landing and stream commands touch only their worktree | `tests/test-git-steps.sh` |
| 5.1 | Live checks of requests and agents in Codex | `tests/scenarios.sh`, `tests/harness-claude-code.sh`, `tests/harness-antigravity.sh`, `tests/harness-codex.sh`, `tests/judge.sh`, `tests/test-scenarios.sh` |
| 6.1 | The rest of `AGENTS.md`, and version 0.8.0 of all three plugins | `AGENTS.md`, the three manifests |

Tasks 2.1 and 2.2 are refactors: what a session reads changes only as "What
changes in the other two plugins" says. Tasks 2.3 and 3.1 change behavior. Task
3.1, a marked risk, is a group of its own. Group 4 needs groups 1 and 2.

### Marked risks

- **3.1, a security hole:** Codex reviews run on the owner's account. A mistake
  lets a reviewer write outside its sandbox.
- **4.4, data loss:** a Codex session, and a Codex stream, sit in the main
  checkout while they work in a worktree. A command that runs in the wrong one
  can stash the owner's work, or delete a worktree's ignored files.
- **5.1, a security hole and data loss:** the live checks change the owner's
  Codex setup. A mistake runs one of the owner's hooks that nobody reviewed,
  leaves trust or a test plugin behind, leaves the owner's own plugin disabled,
  or undoes a change the owner made during the run.

### Exact values

**`tools/build`**

- Each line of `<harness>/takes` is a path under `common/`. A blank line is
  skipped. A harness with no `takes` takes nothing.
- A taken path under `gaps/` fills a gap, and any other goes into the plugin, as
  the design says. Taken Markdown outside `gaps/` gets the forms and the gaps, as
  shared Markdown does.
- New failures, each one line, beside those the build already prints. A taken
  file's `<path>` is its path in a built plugin:

  | Line | When |
  |---|---|
  | `fail <harness>/takes names <path>, which common/ doesn't hold` | A taken path isn't in `common/` |
  | `fail <path> is in common/ and shared/` | A taken path is also in `shared/` |
  | `fail <path> is in common/ and <harness>/plugin/` | A taken path is also in the harness's folder |
  | `fail <harness> fills {{<name>}} twice` | A gap has a fill in `<harness>/gaps/` and a taken one |
  | `fail common/gaps/<name>.md fills no gap` | A taken fill has no gap |
  | `fail <harness> doesn't fill {{<name>}}, in common/<path>` | Taken Markdown has a gap the harness doesn't fill |
  | `fail {{ starts no gap, in common/<path>` | Taken Markdown has a `{{` that starts no gap |

**`tools/release`** doesn't change. It reads Codex's root `plugin.json` as it
reads Antigravity's. `tests/test-release.sh` releases a Codex plugin too.

**What moves to `common/`.** Each keeps its path in the built plugin.

| From | To `common/` | Taken by |
|---|---|---|
| `shared/steps/codex.md` | `steps/codex.md` | Claude Code, Antigravity |
| `codex_check` in `shared/lib/outside-review.sh` | `lib/codex-check.sh` | Claude Code, Antigravity |
| `antigravity/plugin/bin/claude-review` | `bin/claude-review` | Antigravity, Codex |
| `antigravity/gaps/` for `agent-worktree`, `enter-worktree`, `find-worktree`, `in-worktree`, `leave-to-merge`, `leave-worktree`, `prompt-worktree`, `resume-worktree`, `return-to-worktree` and `worktrees` | `gaps/` | Antigravity, Codex |
| The first, second and last bullets of `antigravity/plugin/harness/shell.md` | `harness/worktree.md`, under `## Working in a worktree` | Antigravity, Codex |
| The loop in `claude-code/plugin/hooks/session-start` | `lib/startup.sh` | Claude Code, Codex |

**New gaps in shared text.** Claude Code's and Antigravity's fills are today's
words, so their built text doesn't change.

| Gap | Replaces, in | Claude Code; Antigravity | Codex |
|---|---|---|---|
| `outside-review` | `{{outside}}-review`, in `steps/review.md` and `steps/parallel.md` | `agy-review`; `claude-review` | `"<plugin>/bin/claude-review"` |
| `reviewer-effort` | "Pass no model or effort.", for the reviewer, in `skills/build/SKILL.md` and `steps/review.md` | "Pass no model or effort." in both | "Pass the effort that the Subagents rule gives the reviewer." |
| `told` | "You're told when each finishes.", in `steps/review.md` | The same in both | "Nothing tells you when either finishes: wait for both as the Subagents rule says." |
| `third-name`, `third` | The Codex reviews row in `rules.md`, which becomes `` \| {{third-name}} reviews \| `@ROOT@/steps/{{third}}.md` \| `` | `Codex`, `codex` in both | `Gemini`, `gemini` |

**`templates/coordination.md`** puts `{{in-worktree}}` before each command a
stream runs in its worktree: `git merge --ff-only main` and `git rebase main` at
its start; the inline `git rebase main` in its Files rule; the four lock commands;
both `review-prep` commands and the one inline; and `git status`,
`git rebase --abort`, `git rebase main` and `git diff` in its merge steps. It
wraps "`emce-toolbox:reviewer` agent" onto one line, so that Codex's form finds
it.

**What changes in the other two plugins,** and nothing else does:

- In both: `steps/codex.md`'s two commands; the build skill's rule for a
  worktree with no branch; one line of `templates/coordination.md`, which wraps
  in another place;
  `lib/outside-review.sh`, less `codex_check`; the new `lib/codex-check.sh`, which
  `bin/review-check` sources; the version in the manifest.
- In Claude Code's: the new `lib/startup.sh`, which `hooks/session-start`
  sources. What the hook prints doesn't change.
- In Antigravity's: `cd "<worktree>" && ` before the stream commands in
  `templates/coordination.md`; the new `harness/worktree.md`, which holds three
  bullets of `harness/shell.md`; and `rules/AGENTS.md`, which includes it after
  `../harness/shell.md`, and whose first line adds "Working in a worktree" to the
  headings a subagent follows.

**`AGENTS.md`'s "Who gets what"** adds `harness/worktree.md`: every session, the
builder and the reviewer agent, in Antigravity and Codex. Task 2.1 adds it. Task
6.1 adds Codex's hooks beside Claude Code's, that every Codex subagent gets
`habits.md` and `contracts/standard.md`, the reviewer too, and the rest.

**Codex reviews,** in `common/steps/codex.md`:

```bash
{{in-worktree}}codex exec --sandbox read-only -c approvals_reviewer="user" --ignore-rules -o "<folder>/codex-1.md" - < "<prompt>" > /dev/null 2> "<folder>/codex-1.log"
{{in-worktree}}codex exec --sandbox read-only -c approvals_reviewer="user" --ignore-rules resume -o "<folder>/codex-<round>.md" <session id> - < "<folder>/review-<round>.md" > /dev/null 2> "<folder>/codex-<round>.log"
```

**Codex's plugin,** in `codex/plugin/` but where named:

- `plugin.json`, at the top: `$schema`
  `https://agent-plugins.org/schemas/1.0.0/plugin.schema.json`; `name`
  `emce-toolbox`; `version` `0.7.4`, until task 6.1; `description` "Design, build
  and review in one plugin: a spec approved once, builds that run without waiting
  for the owner, Claude and Gemini reviews, and a fast lane for small changes.";
  the `author`, `homepage`, `repository` and `license` of the other two;
  `keywords` `workflow`, `planning`, `code-review`, `claude` and `gemini`; and
  `"extensions": {"com.openai": {"hooks": "./hooks/hooks.json"}}`. No `skills`
  field, so Codex finds them.
- `hooks/hooks.json`, each hook with `"timeout": 10` and
  `"additionalContextLimit": 0`:

  | Event | Matcher | `command` |
  |---|---|---|
  | `SessionStart` | none | `/bin/bash "${PLUGIN_ROOT}/hooks/session-start"` |
  | `SessionStart` | `compact` | `/bin/bash "${PLUGIN_ROOT}/hooks/compacted"` |
  | `SubagentStart` | none | `/bin/bash "${PLUGIN_ROOT}/hooks/agent-start"` |

- Each hook script finds the plugin as the folder above its own.
- `hooks/session-start` prints `rules.md`, `harness/rules.md`,
  `harness/worktree.md`, `harness/shell.md`, `habits.md` and
  `contracts/standard.md`, with `startup_text`.
- `hooks/agent-start` prints `habits.md`, `contracts/standard.md`,
  `harness/worktree.md` and `harness/shell.md`, with `startup_text`, as plain
  text.
- `hooks/compacted` prints that the conversation was just compacted, and to read
  again the skill, steps file or prompt being followed, and the spec. When
  `build-status`, run in the event's `cwd`, prints a build, it adds: if this
  session runs the build below, load the `emce-toolbox:build` skill too. Then it
  gives what `build-status` printed. It always exits 0.
- `harness/rules.md`:

  ```markdown
  ## Subagents

  Start every subagent fresh, with `fork_turns: "none"`, and pass no model. Unless
  a step says otherwise, pass `reasoning_effort` `"medium"` for routine work,
  `"high"` for judgment work, and `"xhigh"` to the plugin's reviewer. Never `max`,
  `ultra` or `persistent`. To start the plugin's builder or reviewer, begin its
  message with `Read <its file> and follow it.`, then give the prompt the step
  names.

  Nothing wakes you when a subagent or a background command ends. While you need
  one, wait for subagents with `wait_agent`, poll commands with `write_stdin`, and
  don't end your turn.

  ## Parallel sessions

  Planning a spec for parallel sessions is the brainstorm skill's work. The steps
  for parallel sessions are only for running an approved spec.
  ```

- `harness/shell.md`. Wave 2 adds `agy-review` to its last bullet:

  ```markdown
  ## Shell commands

  - `<plugin>` is `@ROOT@`. Run the plugin's scripts by their full path there,
    since Codex doesn't put them on your path.
  - Run these outside the sandbox, with `require_escalated`: git commands that
    write, any other command that writes in `.git` or
    `~/.local/state/emce-toolbox`, `review-check` and `claude-review`.
  ```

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
| `review-prep` | `"<plugin>/bin/review-prep"` |
| `review-check` | `"<plugin>/bin/review-check"` |
| `build-status` | `"<plugin>/bin/build-status"` |

**Codex's own fills.** The worktree fills come from `common/`, and the new gaps
are above.

| Gap | Codex's fill says |
|---|---|
| `archive` | To archive it, run `git -C "<main checkout>" -c status.showUntrackedFiles=normal worktree remove "<worktree>"` and then `git -C "<main checkout>" branch -d "<branch>"`, never forcing either. Archive it only if |
| `before-start`, `builder-settings`, `reviewer-settings`, `report`, `start-check`, `start-more` | Nothing |
| `edit-tool` | `apply_patch` |
| `in-background` | as a background command, outside the sandbox |
| `message` | `followup_task` |
| `notify-check` | The owner says that Codex alerts their phone |
| `notify` | Start your next message to the owner with the decision. |
| `outside`, `outside-name`, `own-name` | `claude`, Claude, GPT |
| `own-id` | Your session id is what `printenv CODEX_THREAD_ID` prints. |
| `quota-check` | `"<plugin>/bin/codex-usage"` shows under 80% of the weekly limit used |
| `quota` | `"<plugin>/bin/codex-usage"` |
| `sandboxes` | Claude Code or Antigravity |
| `start-tool`, `start-prompt` | `spawn_agent`; `message` |
| `start-settings` | `` \| `task_name` \| `stream_` and the stream's name, in lowercase letters, digits and underscores \| `` and `` \| `fork_turns` \| `"none"` \| `` |
| `stream-branch` | A space, then: Every stream, the spare too, first makes its own worktree from the main checkout, with `git worktree add ".worktrees/wave-<n>-<stream>" -b "wave-<n>-<stream>" main`, and works only there. That folder is its `<worktree>`. |
| `woken` | **While any stream is busy,** keep waiting with `wait_agent`: nothing else wakes you. Each time a wait ends, |

**The test runner** builds `CODEX` beside `PLUGIN` and `ANTIGRAVITY`. Every test
that covers both of those covers Codex's too, where Codex has the file.

**`tests/test-names.sh`** reads Codex's paths after `@ROOT@/` in its rules, after
`../../` in its skills, and after `<plugin>/` anywhere, and its scripts after
`"<plugin>/bin/`. Until wave 2, the only files Codex's text may name and not hold
are `bin/codex-usage` and `steps/gemini.md`.

**`test_startup_text_budget`** keeps Claude Code's startup text within 6,600
characters, as now, and Codex's, the six files its `session-start` prints, within
7,700.

**`tests/test-layers.sh`**

- Codex's products: `Codex`, `codex` and `GPT`. Its words: `spawn_agent`,
  `followup_task`, `wait_agent`, `fork_turns`, `reasoning_effort`, `apply_patch`,
  `write_stdin`, `require_escalated`, `CODEX_THREAD_ID`, `codex-usage`,
  `additionalContextLimit` and `<plugin>`.
- A word may belong to more than one harness. `PLUGIN_ROOT` and `claude-review`
  are Antigravity's and Codex's. A plugin fails for a word only when no list it's
  on is its own.
- Codex's plugin names neither `emce-toolbox:builder` nor `emce-toolbox:reviewer`.
- `@ROOT@` resolves in Codex's `harness/shell.md` too.
- Each file in `common/` is taken by at least two harnesses.
- Codex's contract and harness files reach a reader through
  `hooks/session-start`, `hooks/agent-start` and `hooks/hooks.json`.

**The live checks** in Codex:

- No run passes `--dangerously-bypass-hook-trust`. The run trusts the built
  plugin's hooks, and no others: it reads `hooks/list` for the sample project,
  checks that each hook it trusts comes from the built plugin's folder, and adds
  their hashes under `[hooks.state]`, as spike 3 did.
- `harness_done` removes the hooks' trust, the test plugin and its marketplace,
  and turns the owner's own plugin back on if the run turned it off. It removes
  each entry it added, by name, and nothing else, so a change the owner makes
  during the run stays.
- `tests/scenarios.sh --harness codex` runs each request in its own copy of the
  sample project, with the built plugin installed from a local marketplace, as:

  ```bash
  codex exec --json --ephemeral --sandbox workspace-write -c approvals_reviewer="user" --ignore-rules "<request>"
  ```

  So no command leaves the sandbox. `tests/test-scenarios.sh` checks those flags.
- A session's verdict is the plugin files it read, as in Antigravity: the first
  skill or steps file ends it, but `parallel-plan` goes on until it reads
  `contracts/streams.md`, or ends. A read counts when a completed
  `command_execution` item's `command` names a file in the built plugin, and its
  `aggregated_output` holds that file's text, whatever its `exit_code`.
- It runs every request but `dive-in`, whose commits can't leave the sandbox, and
  `parallel`, which waits for wave 2.
- `tests/judge.sh` treats a read of `steps/gemini.md` as unasked, as it does
  `steps/codex.md`.
- `agents` asks a builder and a reviewer, each started as the build skill says,
  which headings of the startup text they have. The reviewer changes no tracked
  file.

**Version:** `0.8.0`, in all three manifests, from task 6.1.

### Checks

| Requirement | Check |
|---|---|
| What `common/` and `takes` make, and each new failure | `tests/test-build.sh` |
| The release finds Codex's manifest | `tests/test-release.sh` |
| A build in a worktree with no branch takes the branch it started from as its base, and lands only its own commits | `tests/test-git-steps.sh` |
| Claude Code's and Antigravity's plugins change only as listed | An agent run after group 2, and again at the end: `diff -r` against both plugins built from the wave's base. They differ only as "What changes in the other two plugins" says |
| Codex reviews keep their sandbox | `tests/test-git-steps.sh` for the commands. An agent run with the owner's settings and rules: a review asked to write a file, and one asked to run `git -c user.name=t tag x`, do neither, first or resumed |
| Antigravity's builder and reviewer get the worktree rules | `tests/harness-antigravity.sh`'s agents check names "Working in a worktree", and `tests/scenarios.sh --harness antigravity --scenario agents` runs once |
| Every path, script and skill each plugin's text names is there | `tests/test-names.sh` |
| All three plugins' commands need no permission prompt | `tests/test-commands.sh` |
| All three plugins share a name and version | `tests/test-manifest.sh` |
| Codex's hooks print what they should, and fail quietly. Its startup text keeps to its budget | `tests/test-codex-hooks.sh`, and `test_startup_text_budget` |
| No plugin names another harness's words, and no agent name is left in Codex's | `tests/test-layers.sh` |
| Codex's build, landing and stream commands touch only their worktree | `tests/test-git-steps.sh`, from the main checkout, with the owner's uncommitted file there and an ignored file in the worktree |
| Codex's plugin installs, its skills are listed as `emce-toolbox:<skill>`, and requests start the right one | `tests/scenarios.sh --harness codex`, run once by this build |
| A builder and a reviewer in Codex get their text, and the reviewer edits nothing | `tests/scenarios.sh --harness codex --scenario agents`, run once by this build |
| `parallel-plan` passes only after both reads, and a brainstorm that reads the streams contract unasked fails | `tests/test-scenarios.sh`, on hand-written Codex transcripts |
| The live checks trust only the built plugin's hooks, keep the owner's trust as it was, and take back only what they added | An agent run, with an untrusted marker hook of its own where Codex would load it: the plugin's hooks run, the marker's doesn't, and the owner's trusted hooks keep their trust. Then a change to `~/.codex/config.toml` made during a run is still there after it. Each after a run that passes, one whose setup fails, and one stopped partway |
| A build runs in Codex | Agent runs of a one-task approved spec with `codex exec`: from a checkout under `~/Development`, and from a detached worktree that `codex exec --worktree` made. The builder's edits, the ledger's place and `Base:`, the reviewed range and the landing are right. The owner's uncommitted file in the main checkout stays, and a worktree that was there before stays |
| The skills keep their guidance | During the branch review: an agent run compares each of Codex's four built skills with its shared source, once |
| Claude Code still works | `tests/scenarios.sh --scenario agents` and `--scenario compaction`, each run once by this build |
| Nothing else broke | The offline tests, on macOS and on Linux |

**Finished** means every task is committed, the checks above pass, and all three
versions are 0.8.0.

**Hand checks, for the owner,** once wave 1 is merged:

- In the Codex desktop app, in a worktree thread, with the built plugin
  installed as the live checks install it, build a one-task approved spec. It
  lands, and the main checkout's own changes stay.
- Run `tools/release claude-code` and `tools/release antigravity`, and push
  `main` with both. Update both plugins. Each shows 0.8.0.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A taken file missing, also in `shared/`, or also in the harness's folder | In `tests/test-build.sh`: one `fail` line each, and nothing built |
| A gap filled in `<harness>/gaps/` and from `common/`, or a taken fill with no gap | In `tests/test-build.sh`: refused |
| A taken Markdown file with a form and a gap | In `tests/test-build.sh`: both written, as in shared text |
| A form's words split across two lines | In `tests/test-layers.sh`: an agent name left in Codex's plugin fails |
| A plugin path with a space or an `&` | In `tests/test-codex-hooks.sh`: `@ROOT@` is filled with the path as it is. In `tests/test-git-steps.sh`: a quoted script path runs |
| A startup file missing | In `tests/test-codex-hooks.sh`: the rest print |
| A compaction event with no `cwd`, or one outside git | In `tests/test-codex-hooks.sh`: the note without a build, and exit 0 |
| A Codex stream's commands, run from the main checkout | In `tests/test-git-steps.sh`: they act on the stream's worktree, and the owner's uncommitted file stays |
| A stream archived with work not merged, or with an untracked file while `status.showUntrackedFiles` is `no` | In `tests/test-git-steps.sh`: by Codex's text, `worktree remove` or `branch -d` refuses, and the work stays |
| A Codex review resumed | In `tests/test-git-steps.sh`: the stub `codex` gets `--sandbox read-only`, `approvals_reviewer="user"` and `--ignore-rules` before `resume` |
| A scenario run stopped partway, or whose setup fails | `harness_done` runs, by the agent run in Checks |
| A Codex transcript that names a plugin file in a failed command, or in one that never opens it | In `tests/test-scenarios.sh`: not a read |
| A build started in a detached worktree made from `feature`, which is a commit ahead of `main`, while the main checkout is on `main` | In `tests/test-git-steps.sh`: by the text, its `Base:` is `feature`, its branch review covers only its own commits, its landing stops when the main checkout isn't on `feature`, and the worktree stays |
| A detached worktree whose commit two branches share, or none | In `tests/test-git-steps.sh`: the text's command lists both, or nothing, so the build asks the owner |

## Wave 2 outline

Status: draft

**Size:** Medium, 9 tasks. It builds on wave 1's branch, once wave 1 has landed.

### Shape

- **`$PLUGIN_DATA/current`:** a link to the installed plugin's folder, which
  Codex's `session-start` and `agent-start` keep current, and with which they fill
  in `@ROOT@`. Group 1. Every later group names scripts through it.
- **`codex/plugin/bin/codex-rules`:** prints the rule set, one `prefix_rule` a
  line, with this install's `<plugin>` path. Group 1. `review-check` and the
  README use it.
- **Codex's `bin/review-check claude|gemini`:** first checks, with
  `codex execpolicy check -r <each file in ~/.codex/rules>`, that each rule
  `codex-rules` prints is in force. Then it runs the reviewer's own `--check`.
  Group 1 for `claude`, group 4 for `gemini`.
- **New gaps,** each filled with today's words in Claude Code and Antigravity:
  `ignore-worktrees`, `locks`, `stream-message`, `to-coordinator` and
  `kickoff-grant`. Groups 2 and 3.
- **`tests/codex-parallel-run.md`:** the brief for the owner's live two-stream run
  in the desktop app. Group 3.
- **New rules and their owners:** that Codex's writing commands are plain and each
  matches a rule, `tests/test-git-steps.sh`; that the rules are in force,
  Codex's `review-check`; the rule set, `bin/codex-rules`.
- **Unwieldy files and copied code:** none.
- **Tests** of `review-check` and `codex-rules` use `tests/stub/codex`, which gains
  `execpolicy check`. Those of the link give the hooks a `PLUGIN_DATA` of their
  own, at a path with a space.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | Codex's hooks keep `$PLUGIN_DATA/current`, and fill in `@ROOT@` with it. First check the unverified fact live | `codex/plugin/hooks/`, `tests/test-codex-hooks.sh` |
| 1.2 | `bin/codex-rules`, and `review-check claude` checks the rules | `codex/plugin/bin/`, `tests/stub/codex`, `tests/test-claude-review.sh` |
| 2.1 | Shared text names where main-checkout commands run, and gets `ignore-worktrees` and `locks`. `harness/worktree.md` keeps only the `<worktree>` bullet. Claude Code's and Antigravity's text change only as listed | `shared/`, `common/`, both `gaps/`, `antigravity/plugin/harness/shell.md`, `tests/test-git-steps.sh` |
| 2.2 | Codex's commands become plain: its fills, its form and its `harness/shell.md`. Every writing command in its built text is plain and matches a rule | `codex/`, `tests/test-git-steps.sh`, `tests/test-hooks.sh` |
| 3.1 | Parallel sessions as Desktop chats: the new gaps `stream-message`, `to-coordinator` and `kickoff-grant`, and Codex's parallel fills | `shared/steps/parallel.md`, `shared/templates/coordination.md`, all `gaps/`, `tests/test-names.sh`, `tests/test-layers.sh`, `tests/test-git-steps.sh` |
| 3.2 | The owner's brief for the live two-stream run | `tests/codex-parallel-run.md` |
| 4.1 | Gemini reviews in Codex: `steps/gemini.md`, `review-check gemini`, and `agy-review` moved to `common/` | `codex/plugin/steps/gemini.md`, `common/bin/agy-review`, both `takes`, `codex/plugin/bin/`, `tests/test-names.sh`, `tests/test-claude-review.sh` |
| 5.1 | The marketplace file on the branch `codex`, and the README's Codex section | `codex/plugin/.agents/plugins/marketplace.json`, `README.md` |
| 5.2 | `AGENTS.md`, and version 0.9.0 of all three plugins | `AGENTS.md`, the three manifests |

Task 2.1 is a refactor. Group 2 needs group 1's link, and group 3 needs group 2.

### Marked risks

- **1.2, a security hole:** each rule runs a command outside the sandbox, in any
  repository. One broader than the plugin needs, such as one for `lockf` or for
  `git -C`, would let any command run unsandboxed. Even the narrow set allows
  what follows its prefix: `git rebase --exec <command>` would run that command
  unsandboxed, and `git -c status.showUntrackedFiles=normal worktree remove
  --force` would drop a dirty worktree. The plugin's text never writes either.
  The owner's own `git -c` rule already allows more than both.
- **2.2, data loss:** with no `cd` in its text, a command whose `workdir` is
  missed runs in the session's own folder, the main checkout, where it can stash
  or rebase the owner's work.
- **3.1, data loss:** about a minute after `set_thread_archived`, the app removes
  the stream's worktree, dirty or not, ignored files and all.

### Exact values

**The rule set** that `codex-rules` prints, and nothing else:

```text
prefix_rule(pattern=["git", "switch", "-c"], decision="allow")
prefix_rule(pattern=["git", "add"], decision="allow")
prefix_rule(pattern=["git", "commit"], decision="allow")
prefix_rule(pattern=["git", "worktree", "add"], decision="allow")
prefix_rule(pattern=["git", "-c", "status.showUntrackedFiles=normal", "worktree", "remove"], decision="allow")
prefix_rule(pattern=["git", "merge", "--ff-only"], decision="allow")
prefix_rule(pattern=["git", "rebase"], decision="allow")
prefix_rule(pattern=["git", "revert"], decision="allow")
prefix_rule(pattern=["git", "stash", "push"], decision="allow")
prefix_rule(pattern=["git", "branch", "-d"], decision="allow")
prefix_rule(pattern=["git", "-c", "core.editor=true", "rebase", "--continue"], decision="allow")
prefix_rule(pattern=["git", "-c", "core.editor=true", "revert", "--continue"], decision="allow")
prefix_rule(pattern=["<plugin>/bin/review-check"], decision="allow")
prefix_rule(pattern=["<plugin>/bin/claude-review"], decision="allow")
prefix_rule(pattern=["<plugin>/bin/agy-review"], decision="allow")
```

`<plugin>` is the link's full path. The last line comes with task 4.1.

**Codex's `review-check`,** beside the lines it prints today:

| Line | When |
|---|---|
| `fail the rules don't let <command> run: run "<plugin>/bin/codex-rules" > ~/.codex/rules/emce-toolbox.rules` | A rule isn't in force |
| `fail codex not installed` | No `codex` |
| `fail usage: review-check claude\|gemini` | Any other argument |

**Codex's `harness/shell.md`:**

```markdown
## Shell commands

- `<plugin>` is `@ROOT@`. Run the plugin's scripts by their full path there,
  since Codex doesn't put them on your path.
- Every command starts in your session's own folder. Run one that belongs
  elsewhere, such as in `<worktree>` or the main checkout, with `workdir` set to
  that folder. Never start a git command that writes with `cd`, or join it to
  another with `&&`: no rule matches it then, and the sandbox refuses it.
- Put `-c core.editor=true` after `git` when the command would open an editor,
  such as `git -c core.editor=true rebase --continue`.
```

Antigravity's `harness/shell.md` takes back its `cd` and `GIT_EDITOR=true`
bullets, and `common/harness/worktree.md` keeps only the bullet that says what
`<worktree>` is. Codex's startup text stays within 7,700 characters.

**Codex's form,** added after the others: `git -C "<main checkout>" ` becomes
`git `.

**Shared text.** Where a command runs in the main checkout, the step says so: "in
the main checkout". That covers landing's steps 4 and 5, coordination's merge
steps, and the command landing gives the owner, which says to run it there.

**New gaps:**

| Gap | Replaces | Claude Code; Antigravity | Codex |
|---|---|---|---|
| `ignore-worktrees` | The build skill's `printf '\n{{worktrees}}/\n' >> "$(git rev-parse --git-path info/exclude)"` | That line in both | `mkdir -p .worktrees && printf '*\n' > .worktrees/.gitignore` |
| `locks` | `~/.local/state/emce-toolbox`, in parallel and coordination | That path in both | `/tmp/emce-toolbox` |
| `stream-message` | `{{message}}` where the coordinator answers a stream, in parallel | `SendMessage`; `send_message` | `send_message_to_thread` |
| `to-coordinator` | "use `{{message}}`, to the session id in the first row of Streams." in coordination | "use `SendMessage`, to the session id in the first row of Streams."; the same with `send_message` | "end your turn with the message as your last one, after any work that doesn't depend on its answer. The coordinator reads it there." |
| `kickoff-grant` | A new last item in kickoff's message to the owner | Nothing in both | "- that their go also lets you create the wave's chats and send them assignments, decisions and follow-ups until the pause;" |

**Codex's fills that change:**

| Gap | Codex's fill says |
|---|---|
| `in-worktree` | Nothing |
| `agent-worktree` | When the prompt names a working tree, work only there: pass `workdir` set to it with each command, and name files by their full paths. |
| `start-check` | `` \| `create_thread` is available \| Streams can't run, as outside the Codex desktop app. Say so \| `` |
| `start-tool`, `start-prompt` | `create_thread`, resolving its pending id with `wait_threads` one at a time; the first message |
| `start-settings` | `` \| `environment` \| `{"type": "worktree", "startingState": {"type": "branch", "branchName": "main"}}` \| `` |
| `woken` | **While any stream is busy,** keep waiting with `wait_threads`, passing each chat's last cursor: nothing else wakes you. Each time a wait ends, |
| `quota-check`, `quota` | `get_usage_limits` shows under 80% used of the window of 10,080 minutes; `get_usage_limits` |
| `archive` | To archive it, call `set_thread_archived`. The app removes its worktree a minute later, dirty or not. Then run `git branch -d "<branch>"` in the main checkout, never `-D`. Archive it only if |
| `stream-branch` | A space, then: Every stream, the spare too, first runs `git switch -c "wave-<n>-<stream>"`, since its worktree starts with no branch, and the coordinator records the branch git reports. |

Codex no longer takes `in-worktree` and `agent-worktree` from `common/`. Every
other worktree fill it takes stays.

**`tests/codex-parallel-run.md`** is a brief that a Codex desktop chat follows, as
the Desktop spikes did. It makes a throwaway project under `~/Development` with an
approved spec cut into two small streams, installs the built plugin and asks the
owner to trust its hooks and install `codex-rules`' output. It runs the parallel
steps to the pause, and reports: both streams merged into `main`; each worktree
removed and each branch deleted; the outside review run in each stream; no
approval refused; and `~/.codex` as it was.

**`README.md`'s Codex section:** the install and update commands; trusting the
hooks after each update; the rule set, `"<plugin>/bin/codex-rules" >
~/.codex/rules/emce-toolbox.rules`; that parallel sessions run only in the
desktop app, which asks for leave to message the streams; and
`agents.max_concurrent_threads_per_session` for more than two subagents at once.

**Version:** `0.9.0`, in all three manifests. The push adds `codex`.

### Checks

| Requirement | Check |
|---|---|
| The link, and `@ROOT@` filled with it | `tests/test-codex-hooks.sh`, and the live fact first, in task 1.1 |
| `codex-rules` prints exactly the set, and `review-check` fails on each missing rule | `tests/test-claude-review.sh` |
| Every writing command in Codex's built text is plain and matches a rule; none starts with `cd`, keeps `git -C "<main checkout>"` or `GIT_EDITOR=`, or is joined to another command with `&&` | `tests/test-git-steps.sh` |
| Codex's commands, run in the folder their step names, touch only that folder | `tests/test-git-steps.sh`, from the main checkout, with the owner's uncommitted file there |
| A stream isn't archived while its worktree holds anything | `tests/test-git-steps.sh`, by Codex's text |
| Claude Code's and Antigravity's plugins change only as listed | An agent run: `diff -r` against both built from wave 1's tip |
| A build runs in Codex with its outside review, and asks for no approval | Agent runs of a one-task spec with `codex exec`, from a main checkout and from a detached worktree, with the rules installed |
| Codex's requests and agents still work | `tests/scenarios.sh --harness codex`, run once |
| Parallel sessions run in the desktop app | The owner's run of `tests/codex-parallel-run.md` |
| Nothing else broke | The offline tests, on macOS and on Linux |

**Finished** means every task is committed, the checks above pass, and all three
versions are 0.9.0.

**Hand checks, for the owner:** the live parallel run; then run `tools/release`
for all three harnesses, push, and install Codex's plugin with the README's
commands. It shows 0.9.0.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A writing git command in Codex's text that starts with `cd`, keeps `git -C "<main checkout>"`, or is joined to another with `&&` | In `tests/test-git-steps.sh`: fails |
| A writing git command in Codex's text that no rule matches | In `tests/test-git-steps.sh`: fails |
| A rule broader than the set, or one missing | In `tests/test-claude-review.sh`: `review-check` names it |
| No `PLUGIN_DATA`, or a `PLUGIN_DATA` with a space | In `tests/test-codex-hooks.sh`: the hooks fill `@ROOT@` with the plugin's own folder, or the link, quoted |
| A stream with an untracked or ignored file at archive time | In `tests/test-git-steps.sh`: by Codex's text, it isn't archived |
| Two pending `create_thread` ids | Codex's fill resolves them one at a time |
