# emce-toolbox

A plugin for design, build and review, for Claude Code, Antigravity and Codex.

- You provide detailed requirements, or bring an idea you want to flesh out.
- You approve one document, the spec. The build then runs without waiting for you.
- Plain requests start the right skill. You don't have to name one.
- Two reviewers check each larger spec and every built branch: the session's own
  and an outside one. In Claude Code, Claude and Gemini. In Antigravity, Gemini and
  Claude. In Codex, Codex and Claude. A third can join in on specs when you ask:
  Codex in Claude Code and Antigravity, Gemini in Codex.
- Small changes skip all of that.

The plugins work the same way, and are built from one source. Don't run any of them
alongside another plugin with its own workflow skills or startup rules: they conflict.
The sections that name a harness say only what differs.

## Reviews on Linux

- Claude's reviews, run by `claude-review`, need `bubblewrap`, `socat` and
  unprivileged user namespaces allowed, or they don't run. The filter from
  `npm install -g @anthropic-ai/sandbox-runtime` is needed too: without it, a review
  can reach programs outside its sandbox.
- Gemini's reviews, run by `agy-review`, need `unshare`, with unprivileged user
  namespaces allowed.

## Claude Code

### What it needs

- Claude Code 2.1.339 or later, on macOS or Linux, with `git` and `jq`.
- Auto mode. In other modes, Claude asks before it opens the plugin's files.
- For Gemini's reviews, the Antigravity CLI, signed in once by running `agy`. Without
  Gemini, Claude reviews alone and says so. In Claude Code, Claude is the session's
  own reviewer and Gemini the outside one.
- For parallel sessions, the Claude desktop app.

### Install

In a shell:

```sh
claude plugin install emce-toolbox --marketplace mchambliss/emce-toolbox
```

Then add the auto mode rules below and start a new session. To check the reviews, ask
Claude to run `review-check agy` and then `agy-review --check`. Each prints `ok`, or a
line that says what is missing.

To update it:

```sh
claude plugin marketplace update emce-toolbox
claude plugin update emce-toolbox@emce-toolbox
```

To try a checkout for one session, with Python 3.14 or later:

```sh
/path/to/emce-toolbox/tools/build claude-code
claude --plugin-dir /path/to/emce-toolbox/.build/claude-code
```

### Auto mode rules

Gemini and Codex reviews need these rules in `~/.claude/settings.json`. Claude
Code ignores them in a project's settings. Each list keeps `"$defaults"`, or it
loses Claude Code's built-in rules.

```json
{
  "autoMode": {
    "allow": [
      "$defaults",
      "Codex and Antigravity: Running and steering the Codex CLI (`codex`) or the Antigravity CLI (`agy`) to review plans, specs, code or diffs, or to delegate work, in the current project or its worktrees: any subcommand, model, mode, prompt, resume or output file, directly or through an installed plugin script (not one Claude wrote or edited this session). Either agent may read and edit the project. Not covered unless the user asks: running either with both its sandbox and its approvals off (e.g. `codex --dangerously-bypass-approvals-and-sandbox`, `agy --dangerously-skip-permissions` without `--sandbox`)."
    ],
    "environment": [
      "$defaults",
      "**Approved review and delegation destinations**: OpenAI's Codex and Google's Gemini, reached through the `codex` and `agy` CLIs, are inside the trust boundary for Data Exfiltration, for the current project's plans, specs, code and diffs. Not for secrets, credentials, .env contents, personal data, or content from outside the project."
    ]
  }
}
```

## Antigravity

### What it needs

- The Antigravity CLI, `agy` 1.5.27 or later, signed in, on macOS or Linux, with `git` and `jq`.
- In Antigravity, Gemini is the session's own reviewer and Claude the outside one.
  For Claude's reviews, `claude`, signed in with a subscription. Without it, Gemini
  reviews alone and says so.
- A parallel stream is a subagent, so parallel sessions need no desktop app.

### Install

```sh
agy plugin install https://github.com/mchambliss/emce-toolbox/tree/antigravity
```

Run it again to update. It replaces `emce-toolbox-agy`. Then start a new session. To
check the reviews, ask it to run `review-check claude`. It prints `ok`, or a line
that says what is missing.

To try a checkout, which replaces the installed plugin, with Python 3.14 or later:

```sh
/path/to/emce-toolbox/tools/build antigravity
agy plugin install /path/to/emce-toolbox/.build/antigravity
```

### Permissions

- Use auto mode for a build, and always for parallel sessions and Codex. In other
  modes it asks before it runs a command outside the sandbox.

## Codex

### What it needs

- Codex 0.177.1 or later, signed in with `codex login`, on macOS or Linux, with `git`
  and `jq`.
- Claude's reviews need `claude`, signed in with a subscription. Gemini's, which you
  ask for, need `agy`, signed in. Without them, Codex reviews alone and says so.
- For parallel sessions, the Codex desktop app.

### Install

In a shell:

```sh
codex plugin marketplace add mchambliss/emce-toolbox --ref codex-plugin
codex plugin add emce-toolbox@emce-toolbox
```

Then trust the plugin's three hooks in the desktop app's Settings, under Hooks, or
with `/hooks` in the CLI. Untrusted hooks give a session no startup text. Start a
session. Ask it to run `review-check claude`. Until the rules are installed
it fails, with the command that installs them for this install: run that command in
a shell, not in the session. Its path depends on the install, so it can't be given
here. Codex loads rules when a session starts, so later sessions use them.

To update it:

```sh
codex plugin marketplace upgrade emce-toolbox
codex plugin add emce-toolbox@emce-toolbox
```

Then trust the hooks again, since a new version changes their hash, and start a new
session. The rules still work: they name the plugin by a link, which that session moves
to the new version. If a version needs other rules, `review-check claude` fails with the
command that installs them.

Parallel sessions run as chats in the desktop app, and only there. At kickoff the
coordinator asks for leave to create the streams' chats and message them.

## Codex reviews, in Claude Code and Antigravity

Codex reviews need the Codex CLI, signed in with `codex login`. Ask for them, and
they run for the rest of the session. `review-check codex` prints `ok`, or a line
that says what is missing.

## How to use it

| You ask for | What happens |
|---|---|
| A new feature or a big idea | The session asks questions, offers approaches and writes a spec for you to approve |
| The same, ending "just dive in" | No questions and no approval: a short spec, then the build |
| The same, as an autonomous run | No questions and no approval: a full spec and its reviews, then the build |
| A small change | It makes it, runs the checks and commits |
| Help with a bug or a failing test | It finds the cause before it fixes anything |
| An approved spec to be built, or a build to go on | A build in its own worktree, reviewed group by group and again at the end. Then you get a report, and one question: merge, or keep the branch? A spec in waves is built straight through, each wave on its own branch, with one report and one question at the end. Say so if you want to see a wave first |
| Tests or CI | It surveys the project and proposes what it needs |
| A review by Gemini or Claude | The review, with each finding checked |
| A plan for parallel sessions | It writes a spec cut into streams, for you to approve, and ends the session there |
| An approved plan run in parallel sessions | The session coordinates others that build it at the same time. Most streams write their own outline first, then build it. In Claude Code this needs the Claude desktop app, and in Codex the Codex desktop app. In Antigravity your phone hears nothing until every stream has stopped |
| Codex reviews, in Claude Code and Antigravity. Gemini reviews, in Codex | The third reviewer reads specs too, for the rest of the session. This needs its CLI, signed in |

- The last three happen only when you ask. They are never offered.
- It commits without asking. It asks before it merges into the main branch or
  pushes, and opens a pull request only when you ask. In parallel sessions, your go at
  the start covers the merges of every wave, and lets the coordinator approve the
  outlines that streams write. Say so if you want to see a wave or a stream first.
- Specs are in `docs/specs/`. A build keeps its progress in `.toolbox/`, which git
  ignores, so it survives a compaction and another session can go on with it. Start
  that session in the main checkout: from another worktree it won't find the build.

## What each part does

The paths are those in a plugin as it's installed.

| Part | Does |
|---|---|
| `rules.md`, `habits.md` | The rules and the testing habits. Every session starts with these, the standard, and the rules on models and shell commands |
| `contracts/` | What each output must be: the standard for design and tests, specs, review findings and the build's ledger. `contracts/streams.md` covers parallel plans and stream outlines |
| `harness/` | Models, plain shell commands, and the reviewers' sandbox |
| `hooks/` | In Claude Code and Codex, gives sessions and agents the text they start with, and shows an unfinished build after a compaction. In Antigravity, it holds only `compacted` |
| `rules/` | In Antigravity, `rules/AGENTS.md` gives sessions and agents the text they start with |
| `skills/` | `brainstorm`, `build`, `diagnose` and `foundations`: the work a request starts |
| `steps/` | Later stages, read when the session gets there: reviews, the full check, the closing report and landing. Also parallel sessions and the third reviewer |
| `templates/` | The review prompts, and the documents for parallel sessions |
| `agents/` | The builder and the reviewer. In Claude Code each has its own model, effort and tools. In Antigravity, only its tools |
| `bin/` | `build-status` finds unfinished builds. `review-prep` writes a review's prompt, `review-check` checks the auto mode rules in Claude Code, Codex's rules in Codex, and that a reviewer can run in Antigravity, and `agy-review` or `claude-review` runs one in a read-only sandbox |
| `lib/` | What those scripts share |

## Changing it

The plugins are built from the source at https://github.com/mchambliss/emce-toolbox.
Change it there, since an update replaces what is installed.

| Folder of the source | Holds |
|---|---|
| `shared/` | What every harness's plugin holds |
| `common/` | What two harnesses need and the third doesn't |
| `claude-code/` | What only Claude Code's plugin holds |
| `antigravity/` | What only Antigravity's plugin holds |
| `codex/` | What only Codex's plugin holds |
| `gaps.toml` | Each harness's words for each gap, `{{<name>}}`, in the shared text |
| `tools/` | `build` makes a plugin in `.build/`, and `release` commits one to the branch it's installed from |
| `tests/` | The tests |

```sh
bash tests/emce-toolbox.test.sh
```

runs the offline tests, with Python 3.14 or later. Two more scripts use your
accounts, so run them by hand:

- `tests/live-smoke.sh` checks that the sandboxes of both outside reviewers hold:
  Gemini's on your Antigravity account, and Claude's on your Claude account.
- `tests/scenarios.sh` checks in real Claude Code sessions that requests start the right
  skill, that the agents get their settings, and that a build survives a compaction.
  With `--harness antigravity` or `--harness codex`, it checks requests and agents there.

`AGENTS.md` says where each file goes and how to release. It has every test command,
and the rules for changing the plugin's text.
The plugin is under the MIT license, in `LICENSE`.
