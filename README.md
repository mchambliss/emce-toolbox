# emce-toolbox

A Claude Code plugin for design, build and review.

- You approve one document, the spec. The build then runs without waiting for you.
- Plain requests start the right skill. You don't have to name one.
- Gemini and Claude both review each larger spec and every built branch.
- Small changes skip all of that.

## What it needs

- Claude Code 2.1.339 or later, on macOS or Linux, with `git` and `jq`.
- Auto mode. In other modes, Claude asks before it opens the plugin's files.
- For Gemini's reviews, the Antigravity CLI, signed in once by running `agy`. On
  Linux they also need `unshare`, with unprivileged user namespaces allowed. Without
  Gemini, Claude reviews alone and says so.

## Install

Don't run it alongside another plugin with its own workflow skills or startup rules:
they conflict. In a shell:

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

To try a checkout for one session:

```sh
/path/to/emce-toolbox/tools/build claude-code
claude --plugin-dir /path/to/emce-toolbox/.build/claude-code
```

## Auto mode rules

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

## How to use it

| You ask for | What happens |
|---|---|
| A new feature or a big idea | Claude asks questions, offers approaches and writes a spec for you to approve |
| The same, ending "just dive in" | No questions and no approval: a short spec, then the build |
| A small change | Claude makes it, runs the checks and commits |
| Help with a bug or a failing test | Claude finds the cause before it fixes anything |
| An approved spec to be built, or a build to go on | A build in its own worktree, reviewed group by group and again at the end. Then you get a report, and one question: merge, or keep the branch? |
| Tests or CI | Claude surveys the project and proposes what it needs |
| A review by Gemini or Claude | The review, with each finding checked |
| A plan for parallel sessions | Claude writes a spec cut into streams, for you to approve, and ends the session there |
| An approved plan run in parallel sessions | The session coordinates others that build it at the same time. Most streams write their own outline first, then build it. This needs the Claude desktop app |
| Codex reviews | Codex reviews specs too, for the rest of the session. This needs the Codex CLI, signed in |

- The last three happen only when you ask. Claude never offers them.
- Claude commits without asking. It asks before it merges into the main branch or
  pushes, and opens a pull request only when you ask. In parallel sessions, your go at
  the start of each wave covers the merges, and lets the coordinator approve the
  outlines that streams write.
- Specs are in `docs/specs/`. A build keeps its progress in `.toolbox/`, which git
  ignores, so it survives a compaction and another session can go on with it. Start
  that session in the main checkout: from another worktree it won't find the build.

## What each part does

The paths are those in the plugin as it's installed.

| Part | Does |
|---|---|
| `rules.md`, `habits.md` | The rules and the testing habits. Every session starts with these, the standard, and the rules on models and shell commands |
| `contracts/` | What each output must be: the standard for design and tests, specs, review findings and the build's ledger. `contracts/streams.md` covers parallel plans and stream outlines |
| `harness/` | Models, plain shell commands, and the reviewers' sandbox |
| `hooks/` | Gives sessions and agents the text they start with, and shows an unfinished build after a compaction |
| `skills/` | `brainstorm`, `build`, `diagnose` and `foundations`: the work a request starts |
| `steps/` | Later stages, read when Claude gets there: reviews, the closing report and landing. Also parallel sessions and Codex |
| `templates/` | The review prompts, and the documents for parallel sessions |
| `agents/` | The builder and the reviewer, each with its own model, effort and tools |
| `bin/` | `build-status` finds unfinished builds. `review-prep` writes a review's prompt, `review-check` checks the auto mode rules, and `agy-review` runs Gemini in a read-only sandbox |
| `lib/` | What `agy-review` shares with the Antigravity plugin's script for Claude reviews |

## Changing it

The plugin is built from the source at https://github.com/mchambliss/emce-toolbox.
Change it there, since an update replaces what is installed.

| Folder of the source | Holds |
|---|---|
| `shared/` | What every harness's plugin holds |
| `claude-code/` | What only Claude Code's plugin holds |
| `antigravity/` | What only Antigravity's plugin holds. That plugin isn't released yet |
| `tools/` | `build` makes a plugin in `.build/`, and `release` commits one to the branch that it's installed from |
| `tests/` | The tests |

```sh
bash tests/emce-toolbox.test.sh
```

runs the offline tests. Two more scripts use your accounts, so run them by hand:

- `tests/live-smoke.sh` checks that the sandboxes of both outside reviewers hold:
  Gemini's on your Antigravity account, and Claude's on your Claude account.
- `tests/scenarios.sh` checks in real Claude Code sessions that requests start the right
  skill, that the agents get their settings, and that a build survives a compaction.
  With `--harness antigravity`, it checks the first two there.

`AGENTS.md` says where each file goes and how to release. It has every test command,
and the rules for changing the plugin's text.
The plugin is under the MIT license, in `LICENSE`.
