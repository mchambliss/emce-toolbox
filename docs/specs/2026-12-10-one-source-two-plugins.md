# One source, two plugins

Status: approved 2026-12-10

## Intent and why

This plugin runs in Claude Code. A second one, `emce-toolbox-agy`, does the same
job in Antigravity in its own words, and the two have drifted. The owner wants
this plugin to serve both harnesses, with the same tuned text in each.

One plugin folder for both harnesses would load in each, but only with
workarounds in the text: extra startup rules, longer commands, and pointers that
resolve in one harness and not the other. So this repository becomes the source,
and a script builds a complete, native plugin for each harness from it.

## Goals

1. **One source.** Text that both harnesses can share is in one file, in
   `shared/`. Where a harness forces different words, the shared text has a named
   gap, and each harness fills it.
2. **Native plugins.** Each built plugin is complete and speaks its own harness's
   language: its tools, its paths, its way of naming skills.
3. **Claude Code loses nothing.** What its sessions load stays byte for byte what
   `v0.4.0` holds, but for the version and any change an approved outline lists.
4. **Parity.** Antigravity gets all that Claude Code has, parallel sessions and
   Codex reviews included.
5. **No drift.** Something stops each kind of drift under Staying in step: the
   build or a test where it can, and a review where it can't.
6. **Simple installs.** Claude Code's install command stays the same.
   Antigravity's is
   `agy plugin install https://github.com/mchambliss/emce-toolbox/tree/antigravity`.
7. **A documented layout.** `AGENTS.md` tells an agent where each file goes.

## Non-goals

- Better wording. Shared text changes only to put in a gap.
- The wording and limits of `emce-toolbox-agy`, or its history.
- CI. This repository has none, and the offline tests run by hand on macOS and
  Linux, as the owner approved in `docs/specs/2026-12-09-one-standard.md`.
- Antigravity's Marketplace, any third harness, and Windows.

## Anti-goals

- Shared text bent into words neither harness would choose.
- A rule inside a gap, where the other harness misses it.
- So many gaps that the shared text is hard to read.
- A built copy on `main`, where someone could edit it by mistake.

## Constraints

- `AGENTS.md`. Scripts run on macOS bash 3.2 and on Linux, with `git`, `jq` and
  `perl`.
- Nothing under `docs/` is ever pushed, so no built plugin holds any of it.
- The tag `v0.4.0` is the point to come back to.

## Approaches

| | Approach | Verdict |
|---|---|---|
| A | One folder that both harnesses install | Dropped by the owner: it needs workarounds in the text |
| B | A built plugin per harness, kept on `main` | Dropped: two built copies beside the source, easy to edit by mistake |
| C | A built plugin per harness, on a branch of its own | Picked by the owner |
| — | Each harness's changes as patches to the shared text | Dropped: a patch breaks, or lands wrong, when the shared words change |
| — | One text, and a table of each harness's tools that agents read, as superpowers has | Dropped: agents translate as they go, and the text gets vaguer |

## Design

### Today

The top of the repository is the Claude Code plugin, and the marketplace file
points at it, so an install carries the tests too. `shared-files.txt` lists the
harness-neutral text. The rest names Claude Code's tools. The tests read the
plugin's files from the top of the repository.

### The layout

```text
shared/               what both plugins hold, laid out as in a built plugin
claude-code/plugin/   what only Claude Code's plugin holds, laid out the same way
claude-code/gaps/     Claude Code's words for each gap
antigravity/plugin/   the same, for Antigravity
antigravity/gaps/
tools/                the scripts that build and release
tests/  docs/         as now
```

`.claude-plugin/marketplace.json`, `AGENTS.md`, `CLAUDE.md`, `README.md` and
`LICENSE` stay at the top.

Each harness's files sit two folders down. At the first level, Antigravity would
take the folders for a set of plugins, and install one over the other.

A harness has one name everywhere: its folder, its branch and the scripts'
arguments. The names are `claude-code` and `antigravity`.

### Gaps

- A gap is `{{<name>}}` in a Markdown file in `shared/`. Its name has lowercase
  letters, digits and hyphens.
- `<harness>/gaps/<name>.md` fills it, with the file's text less its final line
  break.
- Text goes into a gap only where a harness forces it: a tool, a command, a path
  or a setting. The rule around it stays in the shared text.
- Each gap has a fill in every harness, and each fill has a gap.

### A built plugin

A built plugin is everything in `shared/` and in `<harness>/plugin/`, with the
gaps filled in, plus `README.md` and `LICENSE`. No file may be in both folders.
The build changes only Markdown from `shared/`, and copies the rest as it is.

The plugin is never edited where it is built. The tests check the built plugin,
since that is what ships.

### A release

`tools/release` commits the built plugin to the local branch named after its
harness. That branch holds nothing else, and has no history in common with
`main`. The owner's word pushes it, with `main`.

Claude Code's marketplace file stays on `main` and points at the branch
`claude-code`. Antigravity has no such file, so its install command names the
branch.

### Antigravity

Each difference below is Antigravity's own, not a choice `emce-toolbox-agy` made.
Only these may shape its folder.

| Antigravity | So its plugin |
|---|---|
| Has its own formats for the manifest, hooks and agents' settings | Has its own of each |
| Can't move a session into a worktree | Starts a build's commands with `cd "<worktree>" && `, and names files by their full paths |
| Has no tool that starts a session | Runs each parallel stream as a subagent with a worktree of its own. The stream first makes itself a branch, since Antigravity deletes the one it gave when the subagent is killed |
| Gives a subagent a model tier and no effort, and gets its report as a message | Has its own models rule and reporting fills |
| Loads startup text from rules files, which reach subagents too | Includes the same startup files as Claude Code's hook prints, and says which part a subagent ignores |
| Has no event for a compaction | Works it out from the conversation's log |
| Fills in no plugin path, and names skills without a prefix | Has the build write each plugin path from the file's own folder, which Antigravity gives its agents, and drop `emce-toolbox:` |
| Has a sandbox for commands that blocks the network and writes to `.git` | Runs the Claude review, and git commands that write, outside it. The review keeps Claude Code's own read-only sandbox |
| Gives git an editor that always fails | Turns the editor off where git would open one |

Its outside reviewer is Claude, and its own reviewer is Gemini. Everyone that
`AGENTS.md` lists for a text still gets it. Antigravity's agents see the rest of
the startup text too: the setting that stops it also hides the project's own
instructions from them.

Two pieces of `emce-toolbox-agy` come over, each cut down: the script that runs
Claude reviews, and the way it finds a compaction. Antigravity has no simpler way
to do either.

The outlines of waves 2 and 3 start from the Antigravity spikes in
`docs/specs/2026-12-10-one-source-two-plugins-review.md`. Where it differs from
this spec, the spec governs.

### Staying in step

| Drift | What stops it |
|---|---|
| A gap that one harness doesn't fill, or a fill with no gap | The build fails |
| A harness's word in shared text | `tests/test-layers.sh`, over `shared/` |
| One harness's tool in the other's built plugin | `tests/test-layers.sh`, from wave 2 |
| A rule in a fill, or in a file only one harness has | Reviews, by the rules in `AGENTS.md` |
| A procedure that both harnesses hold as files of their own, such as parallel sessions if gaps can't cover it | A test that fails when one copy changes, until someone records that they compared it with the other, from wave 3 |

### The waves

| Wave | Builds | Version |
|---|---|---|
| 1 | The layout, the build and the release, with Claude Code's plugin unchanged | 0.5.0 |
| 2 | Antigravity's plugin, but for parallel sessions and Codex. Build, review, landing and the agents move to `shared/`, with gaps. The Claude review script, compaction, and tests over both built plugins | 0.6.0 |
| 3 | Parallel sessions and Codex in Antigravity. Its branch is released, and takes over from `emce-toolbox-agy` | 0.7.0 |

Each wave is merged and pushed before the next starts, and Claude Code runs on it.
Antigravity's branch is released only in wave 3: installing it replaces
`emce-toolbox-agy`, which has the same name. Until then only test sessions load
it. They put its `bin/` first on the path, or they would run the old plugin's
scripts.

## The owner's decisions

All on 2026-12-10:

- This layout, with gaps for what differs, and a built plugin per harness on its
  own branch. It may look convoluted if it is documented, agents can work in it,
  and the core can't drift.
- Neither plugin makes compromises for the other, and they share as much as they
  can.
- This plugin is the source. From `emce-toolbox-agy` comes only what Antigravity
  mechanically needs, such as the Claude review script.
- Antigravity supports parallel sessions. A hard split is fine there, if later
  changes keep the two in step.
- Antigravity's install command names its branch.
- Wave 2 starts before wave 1 is pushed, whatever The waves says.
- The plugin doesn't keep Codex from approving its own way out of its sandbox. The
  owner turns that off in their Codex settings.
- Kept from the layers spec: shared text keeps Claude Code's own forms for paths
  and skill names, and the build maps them for Antigravity.

## My own calls

- **Folder names.** The owner suggested `.claude/` and `.antigravity/`, and agreed
  to `claude/` and `antigravity/`. This spec says `claude-code/`, so that folder
  and branch match. A branch named `claude` can't exist beside the `claude/...`
  branches that the desktop app makes.
- The release script builds what is committed, so that no stray file ships. It
  never pushes.
- `bin/build-status` and `bin/review-prep` move to `shared/` in wave 1. They name
  no harness.
- `shared-files.txt` goes. The folder is the list.
- Three waves, with a release after each.
- The tool words of one harness are checked in the other's built plugin from wave
  2, since until then there is only one.

## Outside facts

All checked on 2026-12-10, with Claude Code 2.1.341 and `agy` 1.5.27 and 1.5.28.
"Tried" means with a throwaway plugin. The addresses were GitHub's, and git
fetched them from a local repository.

| Fact | Source |
|---|---|
| A marketplace entry can point at a git repository's branch, with a `url` source and a `ref` | https://code.claude.com/docs/en/plugins/marketplace-reference.md, and tried |
| A `url` source with an `https://` address is fetched over HTTPS, so a private repository needs GitHub's HTTPS sign-in | https://code.claude.com/docs/en/plugins/host-marketplace.md |
| Claude Code replaces an installed plugin only when its version changes | https://code.claude.com/docs/en/plugins/loading.md, "Versions and updates" |
| Claude Code copies only the plugin's own folder when it installs it | https://code.claude.com/docs/en/plugins/loading.md, "In-place and copied plugins" |
| `agy plugin install` takes a GitHub address ending `/tree/<branch>`. Without it, it takes the default branch, and fails with `could not detect plugin structure` when no plugin is there | Tried |
| Antigravity replaces an installed plugin with one of the same name | Tried |
| Antigravity installs to `~/.gemini/config/plugins/<name>`. Its file tool refuses a path that starts with `~`, but its agents know the full path of each skill and rules file | https://antigravity.google/docs/build-plugins.md, and live sessions |
| In a rules file, Antigravity turns `@../<path>` into a full path only when a space or the end of the line follows it | A live session |
| Given a repository with a plugin in each of two first-level folders, Antigravity installs both. Two folders down, it finds none | Tried |
| Antigravity runs the scripts in an installed plugin's `bin/` by name, but not those of a plugin in a workspace | `agy changelog`, and a live session |
| Antigravity's rules files take 24,000 bytes each, and can include other files with `@[label](path)` | https://antigravity.google/docs/rules.md, and the include in a live session |
| Antigravity's rules reach subagents by default. An agent with `inheritCustomizations: false` gets neither them nor the project's `AGENTS.md` | https://antigravity.google/docs/build-plugins.md, "Subagents", and a live session |
| No Antigravity tool moves a session into a worktree or starts one | A live session's tool definitions |
| On the owner's account, a subagent set to `pro` or `flash` ran Gemini 4 Hydrogen while its session ran Neon. One with neither runs the session's model | A live session's logs, and https://antigravity.google/docs/subagents.md |
| A workspace plugin replaces an installed one of the same name for its project | A live session |
| `agy -p --output-format stream-json` prints an event for each tool call, with a file read's path | A live session |
| `invoke_subagent` takes `inherit`, `flash_lite`, `flash` or `pro`, and no effort. With the workspace `share`, it gives a subagent a worktree and a branch, and removes both when the subagent is killed. A branch the subagent made stays, and the subagent can merge it into `main` | https://antigravity.google/docs/subagents.md, and a live session |
| Antigravity runs `cd "<folder>" && <command>` without asking, wherever it would run the command | The Antigravity spikes |
| Antigravity's hook events are `SessionStart`, `PreInvocation`, `PostInvocation`, `PreToolUse`, `PostToolUse` and `Stop`. None tells of a compaction, but the conversation's log gains a `CHECKPOINT` line | https://antigravity.google/docs/hooks.md, and the Antigravity spikes |
| Antigravity's auto mode approves some commands outside the sandbox by itself. The setting `proceed-in-sandbox` stops them only in other modes | https://antigravity.google/docs/permissions.md |
| Antigravity's sandbox has no network by default, and blocks writes to `.git`. Claude Code's own sandbox can't start inside it | https://antigravity.google/docs/sandbox.md, and live sessions |
| Antigravity's commands get `GIT_EDITOR=false` | A live session |
| Antigravity's desktop app loads a plugin as the command line does. It keeps its own permission rules, and its agents have no option to leave the sandbox | The Antigravity spikes |
| Claude Code has the flags and settings that `claude-review` uses | `claude --help`, and https://code.claude.com/docs/en/settings-reference.md |
| Claude Code's sandbox limits only shell commands. `--restricted` confines its file tools to the working directories, and ignores the user's settings | https://code.claude.com/docs/en/sandboxing.md and cli-reference.md |
| `claude auth status` prints JSON, with `loggedIn` and `authMethod` | Ran it |
| A `PreInvocation` hook gets `transcriptPath`, `artifactDirectoryPath` and `cwd`, and can add a system message. Its commands run in the plugin's folder | https://antigravity.google/docs/hooks.md |
| An agent's file takes `mainAgent`, `subagent` and `tools`. A misspelled tool can hang it | https://antigravity.google/docs/subagents.md |
| A plugin's subagent can run git commands that write outside the sandbox | A live session |
| `agy usage --json` gives each weekly limit under `.command.data.groups[].buckets[]`, with `window` and `remaining_fraction` | Ran it |
| Antigravity's Remote Control notifies the owner's phone only when the main conversation and all its subagents have stopped. No command tells whether it's on: `agy remote-control status` covers only the background daemon | `agy changelog`, 1.5.23, and https://antigravity.google/docs/remote-control.md |
| In Antigravity, a subagent's worktree starts with the main checkout's uncommitted and untracked changes | `agy changelog`, 1.5.5 |
| A message wakes an idle subagent, and subagents nest 10 deep | https://antigravity.google/docs/subagents.md |
| A `schedule` timer wakes a session whose turn has ended. With `TimerCondition` `"any"`, a message cancels it | https://antigravity.google/docs/commands/schedule.md, and a live session's tool definitions |
| `agy usage` needs the network, so it can't run in Antigravity's sandbox | Ran it with the network denied |
| Codex 0.175.0 has `exec`, `exec resume`, `-o` and `login status`. `-c sandbox_mode="read-only"` is deprecated, and still works | `codex --help`, and ran it with the network denied |
| `codex exec` honors the owner's approval settings, so with `approvals_reviewer = "auto_review"` a run in `sandbox_mode="read-only"` wrote a file outside the sandbox. With `approvals_reviewer = "user"` it couldn't, first or resumed | Tried, with Codex 0.175.0 |
| `.claude/.cc-writes` is an empty folder that Claude Code makes again for each sandboxed command. Removing it mid-run did no harm | Tried |
| On Linux, Claude Code's sandbox blocks Unix sockets only with an optional filter, from `npm install -g @anthropic-ai/sandbox-runtime` | https://code.claude.com/docs/en/sandboxing.md |
| `git push --atomic` pushes every branch or none, and fails where the server can't | https://git-scm.com/docs/git-push |
| Claude Code treats a project's `.claude/` as its own settings, and guards edits there | https://code.claude.com/docs/en/permission-modes.md, "Protected paths" |
| Git can't hold the branches `claude` and `claude/x` together, and the desktop app's prefix here is `claude` | Tried, and the app's settings |

## Left to the builder

- How the build fills gaps, and how the release commits without a checkout.
- The names of test functions and helpers, beyond those below.
- The words of `AGENTS.md` and `README.md`.

## Build outline

**Size:** Larger, in three waves.

## Wave 1 outline

Status: approved 2026-12-10

**Size:** Medium, 6 tasks.

### Shape

- **`tools/build <harness> [<out>]`** puts one built plugin in `<out>`, or in
  `.build/<harness>` at the top of the repository. Group 1. Task 2.1's tests, the
  live scripts and `tools/release` use it.
- **`tools/release <harness>`** commits one built plugin to its branch. Group 3.
- Both scripts find the repository by their own path, and take `<out>` from the
  folder they are run in.
- **`PLUGIN`,** set by the test runner: the built Claude Code plugin under test.
  The runner builds it once, in its own temporary folder. Every test that reads a
  file of the plugin reads it there. Group 2.
- **New rules and their owners:** what a built plugin holds and when a build
  fails, `tools/build`; when a release is refused, `tools/release`; that shared
  text names no harness, `tests/test-layers.sh`; where a file goes, `AGENTS.md`.
- **Unwieldy files and copied code:** none. The long test files change only in
  the paths they read.
- **Tests** of both scripts use stand-in sources in temporary folders, and
  `new_repo` for git. Nothing is pushed, so nothing outside is faked.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `tools/build` and its tests | `tools/build`, `tests/test-build.sh`, `.gitignore` |
| 2.1 | Move the files, with `git mv`. The tests and both live scripts use a built plugin | Every file under The move, below; the files in `tests/` that read the plugin's |
| 2.2 | The neutrality test covers all of `shared/`, and `shared-files.txt` goes | `tests/test-layers.sh`, `shared-files.txt` |
| 3.1 | `tools/release` and its tests | `tools/release`, `tests/test-release.sh` |
| 3.2 | The marketplace entry points at the branch. Version 0.5.0 | `.claude-plugin/marketplace.json`, `claude-code/plugin/.claude-plugin/plugin.json`, `tests/test-manifest.sh` |
| 3.3 | The layout, gaps, building and releasing, for agents and for people | `AGENTS.md`, `README.md` |

Group 1 needs no real source. Group 2 is one change to the code's shape: the tests
pass only once the files and their readers have both moved. `AGENTS.md` changes in
group 3, but for any path a test reads from it.

### Marked risks

None. The build never deletes anything but its own `.build/<harness>`, and the
release changes only a local branch.

### Exact values

**The move**

| To | What |
|---|---|
| `shared/` | `rules.md`, `habits.md`, `contracts/`, `bin/build-status`, `bin/review-prep`, `skills/brainstorm/`, `skills/diagnose/`, `skills/foundations/`, `steps/closing-report.md`, `steps/findings.md`, `templates/branch-review.md`, `templates/spec-review.md` |
| `claude-code/plugin/` | `.claude-plugin/plugin.json`, `agents/`, `bin/agy-review`, `bin/review-check`, `harness/`, `hooks/`, `skills/build/`, `steps/codex.md`, `steps/landing.md`, `steps/parallel.md`, `steps/review.md`, `templates/coordination.md`, `templates/stream-start.md` |
| Nowhere | `shared-files.txt` |

Each keeps its path below its new folder. No moved file's text changes but
`plugin.json`'s version. Wave 1 puts no gap in any of them.

**`tools/build`**

- Success prints `plugin=<full path>` and exits 0.
- Failure prints a line for each problem, exits 1, and leaves no new files. A
  shared file's `<path>` in the third line is its path in a built plugin. In the
  fourth, it is from the top of the repository:

  | Line | When |
  |---|---|
  | `fail usage: tools/build <harness> [<out>]` | Bad arguments, or no folder `<harness>/plugin` |
  | `fail <out> exists` | `<out>` was given, and anything is there. It stays as it was |
  | `fail <path> is in shared/ and <harness>/plugin/` | The two folders share a file |
  | `fail <harness> doesn't fill {{<name>}}, in <path>` | A gap has no fill |
  | `fail <harness>/gaps/<name>.md fills no gap` | A fill has no gap |

- It replaces its own `.build/<harness>`, and git ignores `.build/`.
- Executable files stay executable. `.DS_Store` files aren't copied.
- A harness with no `gaps/` folder fills no gap.
- A fill goes in as it is: special characters stay, and a gap inside a fill isn't
  filled. Each of its lines after the first gets the indentation of the line the
  gap is on, and blank ones stay blank. A line that holds only a gap, indented
  or not, goes when the fill is empty.

**`tools/release`**

- It builds what `HEAD` holds, with `HEAD`'s own `tools/build`. Uncommitted work
  changes nothing about it.
- A plugin's manifest is its `.claude-plugin/plugin.json`, or `plugin.json` when
  it has no such file. The version is its `version`.
- Success prints `branch=<harness> commit=<hash>` and exits 0. The current branch,
  the index and the working tree stay as they were.
- The commit's parent is the tip of the local branch, or of `origin`'s when there
  is no local one. With neither, it has none.
- The commit's message is `<version>, built from <hash of HEAD>`. Both hashes are
  full.
- Failure prints one line, or each of the build's, exits 1, and changes no branch:

  | Line | When |
  |---|---|
  | `fail usage: tools/release <harness>` | Bad arguments, or `HEAD` has no folder `<harness>/plugin` |
  | `fail <harness> has no version` | The built plugin's manifest is missing, or gives none |
  | `fail <harness> <version> is already released: raise its version` | The parent's manifest has that version |
  | The build's own lines | The build fails |

**The marketplace entry's source:**

```json
{"source": "url", "url": "https://github.com/mchambliss/emce-toolbox.git", "ref": "claude-code"}
```

**The push,** in `AGENTS.md`, on the owner's word. Both land or neither does:

```bash
git push --atomic origin main claude-code
```

### Checks

| Requirement | Check |
|---|---|
| What `tools/build` makes, and each of its failures | `tests/test-build.sh` |
| What `tools/release` makes, and each of its failures | `tests/test-release.sh` |
| Claude Code's plugin is unchanged | An agent run: build it, unpack `v0.4.0` with `git archive`, and compare with `diff -r`. Only `.claude-plugin/plugin.json` differs, in its version, and `README.md`. `AGENTS.md`, `CLAUDE.md`, `.gitignore`, `docs`, `tests`, `shared-files.txt` and `marketplace.json` are only in `v0.4.0` |
| The built plugin loads | `claude plugin validate .build/claude-code`, and `claude plugin validate .` for the marketplace file |
| The built plugin works in real sessions | `tests/scenarios.sh --scenario agents` and `--scenario compaction`, each run once by this build |
| The marketplace entry names the plugin and its branch | `tests/test-manifest.sh` |
| Shared text names no harness | `tests/test-layers.sh` |
| `AGENTS.md` says where each file goes | The branch review |
| Claude Code's install command still works | A hand check, since it needs the branch on GitHub |
| Nothing else broke | `bash tests/emce-toolbox.test.sh` on macOS, and `orb run -m emce-toolbox-test bash tests/emce-toolbox.test.sh` |

**Finished** means every task is committed, the checks above pass, and the version
is 0.5.0.

**Hand checks, for the owner,** once wave 1 is merged:

- Run `tools/release claude-code`, and push. Then update the plugin with the
  README's two commands. `claude plugin list` shows 0.5.0, and a new session
  starts with "How we work".
- Run the README's install command with `CLAUDE_CONFIG_DIR` set to an empty
  folder, for a first install. It says that it installed the plugin.
- Run `tests/live-smoke.sh`, and the rest of `tests/scenarios.sh`.

### Inputs most likely to break it

| Input | Test, in `tests/test-build.sh` unless named |
|---|---|
| A fill of several lines, in a gap inside a list | Each line is indented as the gap's line is |
| A fill that holds `$`, `&`, a backslash or `{{x}}` | It goes in unchanged |
| A gap alone on its line, with an empty fill, indented and not | The line goes |
| The same file in both folders | It fails, and leaves nothing |
| A gap unfilled, and a fill with no gap, in one build | Both lines print |
| An `<out>` that exists, or has spaces in its path | Refused and untouched; built |
| A script that loses its executable bit | It stays executable, in a build and, in `tests/test-release.sh`, on the branch |
| A folder whose name the repository's `.gitignore` matches | In `tests/test-release.sh`: the branch holds every built file |
| A second release of the same version | In `tests/test-release.sh`: refused, and the branch stays |
| Staged, changed, untracked and ignored files at a release, in `shared/` and elsewhere | In `tests/test-release.sh`: none is on the branch, and all stay as they were |
| A plugin with its manifest at the top, as Antigravity's has | In `tests/test-release.sh`: its version is found, and the same version is refused |
| A release with the branch only on `origin` | In `tests/test-release.sh`: the commit follows `origin`'s, and the same version is refused |

## Wave 2 outline

Status: approved 2026-12-10

**Size:** Medium, 10 tasks.

### Shape

- **`shared/lib/outside-review.sh`:** what both harnesses' review scripts share, so
  that neither copies the other: the arguments, the three files, the result line,
  and reading the reply. A script sources it, defines the functions it calls, and
  calls `outside_review "$@"`. Group 2 builds it, from `bin/agy-review`.

  | The script's function | Does |
  |---|---|
  | `reviewer_check` | Fails unless the reviewer can run |
  | `reviewer_run <prompt> <conversation>` | Runs one review, and prints the reviewer's JSON |
  | `reviewer_reply <json file>` | Takes the conversation and the review out of it, or fails |

- **`antigravity/plugin/`** holds only what Antigravity forces:
  - `bin/claude-review`, one Claude review in Claude Code's read-only sandbox, and
    `bin/review-check`. Group 2;
  - `plugin.json`; `rules/AGENTS.md`, the startup text, as includes;
    `harness/rules.md`, which model a subagent runs on; `harness/shell.md`, how to
    run commands; and `hooks.json` with `hooks/compacted`, which tell a session
    that it was compacted. Group 3.
- **`<harness>/forms`:** what the build writes in place of the shared text's own
  forms. Each line is a form, a tab, and what replaces it. Group 1.
- **`ANTIGRAVITY`,** set by the test runner: the built Antigravity plugin, as
  `PLUGIN` is Claude Code's. Group 3.
- **`tests/scenarios.sh --harness <harness>`:** one runner for both harnesses.
  `tests/harness-<harness>.sh` holds how that harness starts a session, and how to
  judge what it did. Group 4.
- **New rules and their owners:** forms and stray braces, `tools/build`; that
  neither plugin names the other's tools, `tests/test-layers.sh`; that both have
  the same version, `tests/test-manifest.sh`.
- **Copied text:** `harness/sandbox.md` would say the same in both plugins, so it
  moves to `shared/`, with a gap.
- **Unwieldy files:** none.
- **Tests** of `claude-review` use a stand-in `claude`, as those of `agy-review` use
  `tests/stub/agy`. Tests of the hook give it a log of their own.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | `tools/build` writes each harness's forms, and refuses stray braces | `tools/build`, `tests/test-build.sh` |
| 1.2 | The build skill, landing, both agents and the sandbox text move to `shared/`, with gaps, and Claude Code's fills | Those files, `claude-code/gaps/`, the tests that read them |
| 1.3 | The review steps name no product, and move to `shared/` | `steps/review.md`, `claude-code/gaps/`, `tests/test-git-steps.sh` |
| 2.1 | `lib/outside-review.sh`, out of `agy-review` | `shared/lib/outside-review.sh`, `claude-code/plugin/bin/agy-review`, `tests/test-agy-review.sh` |
| 2.2 | `claude-review` and `review-check` | `antigravity/plugin/bin/`, `tests/test-claude-review.sh`, `tests/stub/claude` |
| 2.3 | A live check that Claude's sandbox holds | `tests/live-smoke.sh` |
| 3.1 | The rest of Antigravity's plugin, but for its hook. The runner builds both plugins, and the tests of their text and commands cover both | `antigravity/`, `tests/emce-toolbox.test.sh`, `tests/test-names.sh`, `tests/test-commands.sh`, `tests/test-layers.sh`, `tests/test-manifest.sh`, `tests/test-git-steps.sh`, `tests/test-claude-review.sh`, `tests/live-smoke.sh` |
| 3.2 | The compaction hook | `antigravity/plugin/hooks.json`, `antigravity/plugin/hooks/compacted`, `tests/test-antigravity-hooks.sh` |
| 4.1 | Live checks of requests and agents in Antigravity | `tests/scenarios.sh`, `tests/judge.sh`, `tests/harness-claude-code.sh`, `tests/harness-antigravity.sh`, `tests/test-scenarios.sh` |
| 4.2 | The docs, and version 0.6.0 of both plugins | `AGENTS.md`, `README.md`, both manifests |

Group 2's tests, live and offline, run the two scripts and the shared one from
their sources, since no Antigravity plugin builds before group 3 fills its gaps.
Task 3.1 moves them to the built plugin. `README.md` doesn't give Antigravity's
install command before wave 3.

### Marked risks

- **2.1 and 2.2, a security hole:** both run a reviewer on the owner's account. A
  mistake in its sandbox would let it change the code under review, or read and
  send files from elsewhere on the computer.
- **3.1, data loss:** an Antigravity session sits in the main checkout while it
  builds in a worktree. A landing or build command that runs in the wrong one can
  stash the owner's work, or delete a worktree's ignored files unasked.

### Exact values

**What changes in Claude Code's plugin,** and nothing else does:

- `steps/review.md` speaks of "the outside reviewer" and "your own reviewer", and
  says once which is which. Review files are `outside-<round>.md`, and a ledger's
  entries are `outside <conversation>, own <agent id>`.
- `bin/agy-review` sources `lib/outside-review.sh`, a new file. It behaves as it
  did.
- `plugin.json`'s version, and `README.md`.

**`tools/build`**

- It writes a harness's forms first, in shared Markdown: each line of `forms` in
  turn, as plain text. Then it fills the gaps. A harness with no `forms` file has
  none.
- A `{{` in shared Markdown that starts no gap fails the build, with one line for
  each file: `fail {{ starts no gap, in shared/<path>`.

**Antigravity's forms.** Only a skill may hold the first, since it counts folders
from there. `tests/test-layers.sh` checks that.

| Form | Becomes |
|---|---|
| `${CLAUDE_PLUGIN_ROOT}/` | `../../` |
| `@ROOT@/` | `../` |
| `emce-toolbox:` | nothing |

**The gaps.** Claude Code's fill is always today's words, or nothing where today
has none.

| Gap | In | Antigravity's fill says |
|---|---|---|
| `in-worktree` | Build, landing and review, before every command that runs in the worktree, in a block or in a sentence | `cd "<worktree>" && ` |
| `resume-worktree`, `enter-worktree` | Build | The session stays in its own folder, and names files by their full paths |
| `worktrees` | Build | `.worktrees`, the folder that worktrees go in |
| `prompt-worktree` | Build | A builder's prompt gives the worktree's full path |
| `find-worktree`, `leave-worktree`, `return-to-worktree` | Landing | `<worktree>` is the path that `git worktree list` gives for the build's branch. The session was never in it, unless it started there |
| `message` | Build and review | `send_message` |
| `edit-tool` | Build | `edit_file` |
| `builder-settings`, `reviewer-settings` | The agents | Below |
| `agent-worktree` | The agents | When the prompt names a working tree, work only there: `cd` to it in each command, and name files by their full paths |
| `report` | The agents | Send the report to the parent with `send_message` |
| `sandboxes` | The sandbox text | Claude Code or Codex |
| `outside`, `outside-name`, `own-name` | Review | `claude`, Claude and Gemini. `outside` goes in `review-check {{outside}}` and `{{outside}}-review` |
| `in-background` | Review | With `run_command`, outside the sandbox |

**Antigravity's agents** have `mainAgent: false`, `subagent: true` and these
`tools`:

- the builder: `read_file`, `edit_file`, `write_file`, `run_command`,
  `manage_task`, `search_web`, `send_message`;
- the reviewer: the same, less `edit_file` and `write_file`.

**Antigravity's text**

- `rules/AGENTS.md` first tells any subagent but `self` to follow only the habits,
  the standard and the shell rules. Then it includes `rules.md`,
  `harness/rules.md`, `harness/shell.md`, `habits.md` and `contracts/standard.md`,
  in that order.
- `harness/rules.md`: pass `Model: "flash"` for routine work, and no model for
  judgment work. Never `flash_lite` or `pro`. The plugin's agents name no model.
- `harness/shell.md`: run git commands that write, `review-check` and
  `claude-review` outside the sandbox. Put `GIT_EDITOR=true` before a git command
  that would open an editor, such as `git rebase --continue`.
- Until wave 3, the only files its text may name and not hold are
  `steps/parallel.md` and `steps/codex.md`.

**The compaction hook.** `hooks.json`:

```json
{"emce-toolbox": {"PreInvocation": [{"type": "command", "command": "bash ./hooks/compacted", "timeout": 10}]}}
```

- It counts the lines of the file at `transcriptPath` whose `type` is
  `CHECKPOINT`, and keeps the last count in `scratch/emce-toolbox-compactions`,
  under `artifactDirectoryPath`.
- When the count has grown, it prints
  `{"injectSteps":[{"systemMessage":{"systemMessage":"<text>"}}]}`. The text always
  says that the conversation was just compacted, and to read again the skill,
  steps file or prompt being followed, and the spec. When `build-status`, run in
  `cwd`, prints a build, the text adds: if this session runs the build below, load
  the build skill too. Then it gives what `build-status` printed.
- Otherwise, and whenever it can't read what it needs, it prints `{}`. It always
  exits 0.

**`claude-review`** takes `agy-review`'s arguments, and prints the same lines: `ok`,
`ok conversation=<id>` or `fail <reason>`. `emce-toolbox-agy`'s script, at
`/Users/me/Development/emce-toolbox-agy/bin/claude-review`, is the model. It
keeps none of its retries, locks or `--workdir`.

- From the top of the working tree, it runs `claude -p` with `--model opus`,
  `--effort xhigh`, `--safe-mode`, `--restricted`, `--strict-mcp-config`,
  `--permission-mode dontAsk`, `--permission-prompts none`,
  `--tools "Read,Glob,Grep,Bash"`, `--output-format json` and the settings below.
  It adds `--resume <conversation>` for a later round, and
  `--add-dir <git common directory>` when that lies outside the working tree.
- `<read>` is the working tree and the git common directory. `<write>` is those and
  the git directory:

  ```json
  {
    "autoMemoryEnabled": false,
    "sandbox": {
      "enabled": true, "failIfUnavailable": true,
      "autoAllowBashIfSandboxed": true, "allowUnsandboxedCommands": false,
      "filesystem": {"denyWrite": ["<write>"], "denyRead": ["~"], "allowRead": ["<read>"]},
      "network": {"allowedDomains": []}
    },
    "env": {"GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_NOSYSTEM": "1"}
  }
  ```

- It unsets `ANTHROPIC_API_KEY`, so that a review never bills API credits.
- `--check` fails unless `claude` and `jq` are installed, `claude auth status` gives
  `loggedIn: true` and `authMethod: "claude.ai"`, and the sandbox can start: on
  macOS, `sandbox-exec` runs a command; on Linux, `bwrap` does, and `socat` is
  installed. A review checks the same first.
- However it ends, it removes the `.claude/.cc-writes` that Claude Code leaves at
  the top of the working tree and of the main checkout, and a `.claude/` left
  empty, where they weren't there before.

`review-check claude` prints what `claude-review --check` prints. Any other
argument is `fail usage: review-check claude`.

**The live checks**

- `tests/live-smoke.sh [gemini | claude]` checks one reviewer, or both. Claude's
  probes try a write, a commit, a network call and a read of a secret in the home
  folder, by command and by file tool. A last one resumes a conversation.
- `tests/scenarios.sh --harness <harness>`, with `claude-code` by default. In
  Antigravity:
  - a session is `agy -p "<request>" --mode accept-edits --sandbox
    --output-format stream-json`. It runs in its own copy of the sample project,
    with the built plugin in `.agents/plugins/emce-toolbox`;
  - its settings are `agy-review`'s, less the deny for `write_file(*)`, so it can
    run no command outside the sandbox. It is never in auto mode, which approves
    such commands by itself;
  - the built plugin's `bin/` comes first on its path. The run stops before any
    request when `review-prep` isn't the built one;
  - the first of the plugin's skills or steps files that a session reads is its
    verdict, and ends it. `parallel-plan` goes on until it reads
    `contracts/streams.md` or ends;
  - it runs every request but `dive-in`, whose commits the sandbox blocks, and
    `parallel`, which waits for wave 3. The request for a Gemini review becomes one
    for an outside review, in both harnesses;
  - `agents` asks the builder and the reviewer which of the startup headings and
    which tools they have, and judges by their answers.
- The sample project's instructions move to `AGENTS.md`, which `CLAUDE.md` includes,
  so that both harnesses read them.

**Versions:** Antigravity's manifest starts at `0.5.0`. Task 4.2 raises both to
`0.6.0`.

### Checks

| Requirement | Check |
|---|---|
| Forms, and stray braces | `tests/test-build.sh` |
| Claude Code's plugin changes only as listed | An agent run: `diff -r` against a plugin built from wave 1's last commit. Only `steps/review.md`, `bin/agy-review`, `lib/`, `plugin.json` and `README.md` differ |
| `agy-review` behaves as it did | `tests/test-agy-review.sh`, whose cases don't change, and `tests/live-smoke.sh gemini`, run once by this build |
| Antigravity's plugin loads | `agy plugin validate --strict .build/antigravity` |
| Every path, script and skill that each plugin's text names is there | `tests/test-names.sh` and `tests/test-commands.sh` |
| Neither plugin names the other's tools, and no form of Claude Code's is left in Antigravity's. Names of products don't count | `tests/test-layers.sh` |
| Antigravity's build and landing commands touch only the worktree | `tests/test-git-steps.sh`, which runs them from the main checkout, with the owner's uncommitted file there and an ignored file in the worktree |
| Both plugins have the same version | `tests/test-manifest.sh` |
| The compaction hook | `tests/test-antigravity-hooks.sh` |
| `claude-review`'s arguments, settings and failures | `tests/test-claude-review.sh` |
| Claude's sandbox holds: no write, no commit, no network, and nothing read in the home folder but the working tree and its git directories | `tests/live-smoke.sh claude`, run once by this build, after group 3 |
| Requests start the right skill in Antigravity, and the builder and reviewer get their text and tools | `tests/scenarios.sh --harness antigravity`, run once by this build |
| Claude Code still works | `tests/scenarios.sh --scenario build` and `--scenario agents`, each run once by this build |
| Nothing else broke | The offline tests, on macOS and on Linux |

**Finished** means every task is committed, the checks above pass, and both
versions are 0.6.0.

**Hand checks, for the owner.** In Antigravity's desktop app, in a project with the
built plugin copied to `.agents/plugins/emce-toolbox`:

- Ask for a small feature. It loads the brainstorm skill.
- Run `/compact`, then ask for anything. It's told to read its skill and spec
  again.

Then run `tools/release claude-code`, push as `AGENTS.md` says, and update the
plugin. `claude plugin list` shows 0.6.0.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A form inside a gap's fill | In `tests/test-build.sh`: it stays as it is |
| A fill in an agent's frontmatter | In `tests/test-layers.sh`: each built agent's first line is `---`, and no `{{` is left |
| A landing from the main checkout, with an ignored file in the worktree | In `tests/test-git-steps.sh`: step 1 names the build's branch, and lists that file |
| A log with no checkpoint, one, a second, and the word in a message's text | In `tests/test-antigravity-hooks.sh`: told once for each real one |
| A hook event with no log, a missing folder, or no `jq` | In `tests/test-antigravity-hooks.sh`: `{}`, and exit 0 |
| A `claude` that exits with an error, prints no JSON, resumes another conversation, or is signed out | In `tests/test-claude-review.sh`: one `fail` line each |
| A review from a worktree, whose git directory is outside it | In `tests/test-claude-review.sh`: the settings protect both |
| A review that is interrupted | In `tests/test-claude-review.sh`: nothing of Claude Code's is left behind |

## Wave 3 outline

Status: approved 2026-12-10

**Size:** Medium, 6 tasks.

### Shape

- **The parallel and Codex procedures** move to `shared/`: `steps/parallel.md`,
  `steps/codex.md`, `templates/coordination.md` and `templates/stream-start.md`.
  Gaps cover all that differs, so no procedure is split, and no test for split
  files is needed. Groups 1 and 2.
- **`codex_check`,** in `shared/lib/outside-review.sh`: fails unless Codex is
  installed and signed in. Both harnesses' `review-check` call it. Group 1.
- **`tests/stub/codex`:** a stand-in `codex`, for both harnesses' tests. Group 1.
- **`claude-review`'s cleanup** serves two reviews at once. Group 3.
- **New rules and their owners:** how Antigravity starts, watches and ends a stream,
  its fills; what each harness needs and how to install it, `README.md`.
- **Unwieldy files and copied code:** none, once `codex_check` is shared.
- **Tests** of two reviews at once hold the stand-in `claude` open until a file
  appears, so they wait for a condition.

### Groups

| Task | What | Files |
|---|---|---|
| 1.1 | Codex reviews in both plugins | `steps/codex.md`, `shared/lib/outside-review.sh`, both `bin/review-check`, `antigravity/plugin/harness/shell.md`, `tests/stub/codex`, `tests/test-review-check.sh`, `tests/test-claude-review.sh`, `tests/test-git-steps.sh` |
| 2.1 | Parallel sessions in both plugins | `steps/parallel.md`, `templates/coordination.md`, `templates/stream-start.md`, both `gaps/`, `antigravity/plugin/harness/shell.md`, `tests/test-git-steps.sh`, `tests/test-names.sh`, `tests/test-layers.sh` |
| 2.2 | Antigravity's `parallel` request joins the live checks | `tests/harness-antigravity.sh`, `tests/test-scenarios.sh` |
| 3.1 | Two Claude reviews at once | `antigravity/plugin/bin/claude-review`, `tests/stub/claude`, `tests/test-claude-review.sh` |
| 4.1 | What each harness needs, and how to install and release both | `README.md`, `AGENTS.md` |
| 4.2 | Version 0.7.0 of both plugins | Both manifests |

### Marked risks

- **2.1, data loss:** ending a stream in Antigravity deletes its worktree, and its
  branch too unless the stream made one.
- **3.1, a concurrency bug:** streams review at the same time, and each review cleans
  up the same folder in the main checkout.

### Exact values

**What changes in Claude Code's plugin,** and nothing else does:

- In `steps/parallel.md`, "Claude reviews alone" becomes "Your own reviewer reviews
  alone".
- In `steps/codex.md`, one line wraps in another place.
- `bin/review-check` calls `codex_check`, and `lib/outside-review.sh` holds it. Each
  prints what it did.
- `plugin.json`'s version, and `README.md`.

**New gaps.** Claude Code's fill is today's words, or nothing where today has none.
The words around a gap stay shared, the "If not" column of the checks included.

| Gap | In | Antigravity's fill says |
|---|---|---|
| `start-check` | Parallel, the whole row on starting streams | Nothing: the row goes |
| `notify-check` | Parallel, the check for notifications | The owner says that Remote Control is on |
| `quota-check` | Parallel, the check of the weekly limit | `agy usage --json` shows a `remaining_fraction` over 0.2 for every weekly limit |
| `quota` | Parallel, where waking and the end of a stream read it | `agy usage --json`. Where a share of the limit is named, 80% used is a `remaining_fraction` of 0.2 |
| `before-start` | Parallel, on the owner's go, in place of "The app refuses to start a session in a turn that the owner didn't start." | Just before step 4, `git status --short --untracked-files=normal` prints nothing again: a stream's worktree would get the owner's changes |
| `own-id` | Parallel, on the owner's go | Its own conversation id is its session id |
| `start-tool`, `start-settings`, `start-prompt`, `start-more` | Parallel, the step that starts streams, its table's first rows, the name of its prompt row, and its last row | `invoke_subagent`; `TypeName` `"self"`, `Role` `"Stream <stream>"`, `Workspace` `"share"`; `Prompt`; nothing |
| `woken` | Parallel, before "look for a stream that stopped early" | While a stream is busy, keep one `schedule` timer, with `DurationSeconds` 1800 and `TimerCondition` `"any"`. When it fires, |
| `notify` | Parallel, a decision for the owner | Start the turn's last message with the decision. The owner's phone hears of it only once every stream has stopped |
| `archive` | Parallel, when a stream finishes | Kill it with `manage_subagents`, then run `git branch -d "<branch>"`, never `-D` |
| `stream-branch` | Coordination, at a stream's start | Every stream, the spare too, first runs `git switch -c "wave-<n>-<stream>"`, since ending it deletes the branch it was given. The wave keeps a later stream of the same name apart |
| `leave-to-merge` | Coordination, merging | Nothing to leave: merge from the worktree |

`in-worktree` goes before every command in `steps/codex.md`. `message`, `outside` and
`in-background` serve in these files too.

**What runs outside Antigravity's sandbox:** `harness/shell.md` adds `codex`,
`agy usage`, and any command that writes in `~/.local/state/emce-toolbox`.

**Codex in Antigravity:** `review-check codex` prints `ok`, `fail codex not
installed` or `fail not signed in to codex: run codex login`, and its usage becomes
`review-check claude|codex`.

**`claude-review`'s cleanup,** in place of wave 2's: when it ends, it removes each
`.claude/.cc-writes` and then `.claude/` that is empty, whoever made it, and leaves
any that isn't. `test_claude_review_keeps_what_was_there` then keeps folders that
hold something.

**The live check:** in Antigravity, a `parallel` session goes on past the build skill
until it reads another skill or a steps file, or ends.

**New words** in `tests/test-layers.sh`: `get_session`, `get_usage`,
`archive_session`, `PushNotification` and `remoteControlState` of Claude Code, and
`TimerCondition` of Antigravity.

**`README.md`** gives, for each harness, what it needs, how to install and update it,
and the permissions it needs. For Antigravity:

- `agy plugin install https://github.com/mchambliss/emce-toolbox/tree/antigravity`,
  run again to update. It replaces `emce-toolbox-agy`;
- `claude`, signed in with a subscription, for Claude reviews. On Linux, also
  `bubblewrap`, `socat` and the filter from
  `npm install -g @anthropic-ai/sandbox-runtime`, without which a review can reach
  programs outside its sandbox;
- auto mode for a build, and always for parallel sessions and Codex. In other modes
  it asks before it runs a command outside the sandbox;
- that in a parallel run, the owner's phone hears nothing until every stream stops.

**The push** in `AGENTS.md`, after `tools/release` for each harness:

```bash
git push --atomic origin main claude-code antigravity
```

**Version:** `0.7.0`, in both manifests.

### Checks

| Requirement | Check |
|---|---|
| Claude Code's plugin changes only as listed | An agent run: `diff -r` against a plugin built from wave 2's last commit |
| Every path that each plugin's text names is there, with no exceptions left | `tests/test-names.sh` |
| A stream's commands stay in its worktree and merge only as they say, and Codex's go to the worktree | `tests/test-git-steps.sh`, over both plugins |
| Neither plugin names the other's tools | `tests/test-layers.sh` |
| `review-check codex`, in each plugin | `tests/test-review-check.sh` and `tests/test-claude-review.sh` |
| Two Claude reviews at once both finish, and leave nothing | `tests/test-claude-review.sh`, and an agent run of two real ones from two worktrees |
| A request for parallel sessions starts them | `tests/test-scenarios.sh`, and `tests/scenarios.sh --scenario parallel`, for each harness, run once by this build |
| Antigravity runs a parallel plan | An agent run, in `agy` auto mode, in a throwaway repository with an approved plan of two small streams: both merge into `main`, and no branch or worktree is left but `main`'s |
| Antigravity's plugin loads | `agy plugin validate --strict .build/antigravity` |
| Nothing else broke | The offline tests, on macOS and on Linux |

**Finished** means every task is committed, the checks above pass, and both
versions are 0.7.0.

**Hand checks, for the owner,** once wave 3 is merged:

- Run `tools/release claude-code` and `tools/release antigravity`, and push. Update
  Claude Code's plugin, and install Antigravity's with the README's command. Both
  show 0.7.0.
- In Antigravity's desktop app, ask for a small feature, and run `review-check claude`.
  The brainstorm skill loads, and the check prints `ok`.
- Then archive the `emce-toolbox-agy` repository.

### Inputs most likely to break it

| Input | Test |
|---|---|
| A stream ended with work that isn't merged | In `tests/test-git-steps.sh`: by Antigravity's text, `git branch -d` refuses, and the branch is still there |
| A later wave's stream with the name of an earlier one that is still there | In `tests/test-git-steps.sh`: it makes its own branch |
| A gap that is a whole table row, with an empty fill | In `tests/test-names.sh`: the built `steps/parallel.md` has no empty row |
| A `parallel` session that reads the build skill first | In `tests/test-scenarios.sh`: right, once it reads `steps/parallel.md` |
| Two reviews, the first ending while the second runs | In `tests/test-claude-review.sh`: both print `ok`, and no `.claude/` is left |
| A `.claude/` that the project keeps, with files in it | In `tests/test-claude-review.sh`: it stays |
| Codex missing, or signed out | In `tests/test-review-check.sh` and `tests/test-claude-review.sh`: one `fail` line |
