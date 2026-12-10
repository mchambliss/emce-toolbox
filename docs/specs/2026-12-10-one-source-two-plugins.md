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
| `invoke_subagent` takes `inherit`, `flash_lite`, `flash` or `pro`, and no effort. With the workspace `share`, it gives a subagent a worktree and a branch, and removes both when the subagent is killed. A branch the subagent made stays, and the subagent can merge it into `main` | https://antigravity.google/docs/subagents.md, and a live session |
| Antigravity runs `cd "<folder>" && <command>` without asking, wherever it would run the command | The Antigravity spikes |
| Antigravity's hook events are `SessionStart`, `PreInvocation`, `PostInvocation`, `PreToolUse`, `PostToolUse` and `Stop`. None tells of a compaction, but the conversation's log gains a `CHECKPOINT` line | https://antigravity.google/docs/hooks.md, and the Antigravity spikes |
| Antigravity's sandbox has no network by default, and blocks writes to `.git`. Claude Code's own sandbox can't start inside it | https://antigravity.google/docs/sandbox.md, a live session, and the Antigravity spikes |
| Antigravity's commands get `GIT_EDITOR=false` | A live session |
| Antigravity's desktop app loads a plugin as the command line does. It keeps its own permission rules, and its agents have no option to leave the sandbox | The Antigravity spikes |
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
