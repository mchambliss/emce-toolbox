# emce-toolbox

emce-toolbox is a plugin for Claude Code, Antigravity, and Codex that gives your
coding agent a workflow for planning, building, testing, and reviewing changes. For
larger work, you talk through what you want and approve a written spec. From there,
the agent builds it on a separate branch, runs tests, and gets a review from both its
own model and a second model (such as Gemini or Claude). When it finishes, you get a
report and decide whether to merge or keep the branch.

It works the same way across all three tools.

## Why use it

- **Unattended builds:** Once you approve a spec, the build runs without stopping for
  questions. If the agent hits an ambiguity, it makes a call and logs the decision in
  the closing report so you can review it afterward.
- **Two-model reviews:** Larger specs and every finished branch are reviewed by your
  agent's own model and an outside model (Gemini when you're in Claude Code; Claude
  when you're in Antigravity or Codex). A second model often catches mistakes the
  first one misses.
- **Testing and verification rules:** New behavior and bug fixes start with a failing
  test before the code is written. External details like library versions and API
  behavior are verified live from the web or installed source, and any unfinished or
  skipped work is called out in the report.
- **Fast lane for small changes:** Contained fixes skip the spec, separate branch,
  and reviews so routine edits stay quick.
- **No commands to memorize:** Ask for what you need as you normally would, and the
  agent picks the right workflow.

It's most useful for larger features in projects with tests, when thoroughness is
worth the extra time and usage.

## How a feature gets built

1. Start by describing what you want, even if it's just a rough idea. The agent reads
   the relevant code first so it doesn't ask things it can look up, then asks
   clarifying questions one at a time when an answer would affect what gets built.
2. Once the requirements are clear, the agent lays out two or three approaches with
   their trade-offs, recommends one, and lets you pick the direction.
3. When you tell it to write the spec, it saves a plan in `docs/specs/` covering the
   goals, design, tasks, and how each requirement will be checked. Unless the spec is
   small and low-risk, both models review the draft and the agent fixes what they
   find. It then shares the spec for your approval, along with a list of any
   assumptions or extra decisions it made.
4. Once you approve the spec, the agent runs the build on its own in a separate git
   worktree and branch. Builder agents implement the tasks in groups, with a reviewer
   agent checking each group.
5. Once all tasks are done, both models review the whole branch and your project's
   full test suite runs.
6. Finally, you get a closing report covering what changed, any decisions the agent
   made during the build, and anything left to check by hand, along with the choice
   to merge into your base branch or keep the branch as-is.

Large features are split into **waves**, each sized for one branch and one review.
Approving the spec covers every wave, and they run one after another automatically
unless you ask to review each wave first.

## What you can ask for

| You say something like | What happens |
|---|---|
| "Add a setting for X" (small and contained) | The **fast lane**: it asks only what it must, makes the change, runs the checks and commits |
| "Let's build X" or "I have an idea for Y" | Questions, approaches and a spec for you to approve, then the build |
| The same, ending with "just dive in" | No questions and no approval: a short spec, then straight to the build |
| The same, as an autonomous run | No questions and no approval: it makes every choice itself, writes a full spec, has it reviewed, then builds. Its choices are in the report |
| "This is broken" or "this test fails" | It reproduces the problem and finds the cause before it changes anything. The fix comes with a test that shows the bug |
| "Build the approved spec" or "carry on with the build" | The build, or an unfinished one picked up where it stopped |
| "Set up tests" or "add CI" | It surveys the project and proposes how to run the tests, with the same commands on your machine and in CI |
| "Have Gemini review this" or "have Claude review this" | That review, with each finding checked before you see it |
| "Let's run machine-cleanup" | Surveys leftover processes, containers, VMs, simulators, worktrees, branches, build output, caches and transcripts, proposes what to remove, and removes only what you approve |

Two more happen only when you ask. It never offers them:

- [Parallel sessions](#parallel-sessions), for a large plan.
- [A third reviewer](#a-third-reviewer) for specs.

## What it does without asking

- **It commits** on the branch you're on, small fast-lane changes included.
- **It asks first** before it merges into your main branch or pushes anything.
- **It opens a pull request** only when you ask for one.
- **It checks free disk space at session start.** In an interactive session with
  less than 15% free space, the agent opens its first reply by suggesting
  `machine-cleanup` in another session. At 15% or higher, it adds nothing. Set
  `EMCE_TOOLBOX_NO_DISK_CHECK=1` to suppress it in scripted runs.
- **During a build, it decides questions itself** instead of stopping. The report's
  "Needs your attention" section lists each decision with what it would cost if it's
  wrong. It also lists ideas it didn't act on, review findings still open, and any
  task it set aside after three failed attempts.

It still stops for anything destructive, irreversible or security-sensitive.

## Words you'll see

| Word | Means |
|---|---|
| Spec | The plan you approve: what to build, why, how, and how each part is checked |
| Fast lane | The path for small changes: no spec, branch or review |
| Worktree | A second checkout of your repository, where a build works without touching yours |
| Wave | One slice of a large spec, built and reviewed on its own branch |
| Ledger | A build's progress file. It lets a build survive the agent's context being compacted, and lets another session resume it |
| Ruling | A decision the build made for you |
| Idea | Something worth doing that was beyond the spec. Noted, not built |
| Set aside | A task that failed three times. Its work is saved in a git stash, and its commits are reverted |
| Hand check | Something no test covers, for you to try yourself |

## Requirements

All three harnesses need macOS or Linux, with `git` and `jq`.

Don't run emce-toolbox alongside another plugin that has its own workflow skills or
startup rules. They conflict.

Each harness reviews with its own model, plus an outside one through that model's
command-line tool. If the outside one isn't installed and signed in, the agent's own
model reviews alone, and it tells you so.

| Working in | Own reviewer | Outside reviewer | Third reviewer, if you ask |
|---|---|---|---|
| Claude Code | Claude | Gemini, through the Antigravity CLI, `agy` | Codex |
| Antigravity | Gemini | Claude, through Claude Code, `claude` | Codex |
| Codex | Codex | Claude, through Claude Code, `claude` | Gemini, through `agy` |

Claude's reviews need `claude` signed in with a Claude subscription. They never use an
`ANTHROPIC_API_KEY`, so they don't bill API credits.

**Cost.** A build runs several agents, and every larger spec and branch gets two
reviews, sometimes over more than one round. Larger work draws noticeably on your
usage limits, with both the agent you work in and the outside reviewer.

### On Linux

The outside reviewers run in a read-only sandbox with no network. It needs:

- **For Claude's reviews:** `bubblewrap`, `socat`, and unprivileged user namespaces
  allowed. Without them, Claude's reviews don't run. Also install the filter from
  `npm install -g @anthropic-ai/sandbox-runtime`: without it, a review can reach
  programs outside its sandbox.
- **For Gemini's reviews:** `unshare`, with unprivileged user namespaces allowed.

## Install in Claude Code

You need:

- Claude Code 2.1.339 or later.
- **Auto mode.** In other permission modes, Claude asks before it opens the plugin's
  files.
- For Gemini's reviews, the Antigravity CLI, signed in once by running `agy`.
- For parallel sessions, the Claude desktop app.

1. Install the plugin:

   ```sh
   claude plugin install emce-toolbox --marketplace mchambliss/emce-toolbox
   ```

2. Add the [auto mode rules](#auto-mode-rules) below to `~/.claude/settings.json`.
3. Start a new session.
4. Check the reviews: ask Claude to run `review-check agy`, then `agy-review --check`.
   Each prints `ok`, or a line that says what's missing.

To update:

```sh
claude plugin marketplace update emce-toolbox
claude plugin update emce-toolbox@emce-toolbox
```

### Auto mode rules

Without these rules, auto mode can treat sending your code to Gemini or Codex as data
leaving your machine, and block it. They let Claude run the `agy` and `codex`
command-line tools, and make Gemini and Codex approved destinations for your
project's plans, specs, code and diffs. Secrets, credentials and personal data stay
excluded.

- Put them in `~/.claude/settings.json`. Claude Code ignores them in a project's
  settings.
- Keep `"$defaults"` in each list, or you lose Claude Code's built-in rules.
- If you already have an `autoMode` section, add these entries to its lists.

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

## Install in Antigravity

You need:

- The Antigravity CLI, `agy` 1.5.27 or later, signed in.
- For Claude's reviews, `claude`, signed in with a subscription.
- Auto mode for a build, and always for parallel sessions and Codex reviews. In other
  modes, it asks before each command it runs outside its sandbox.

1. Install the plugin. This also replaces the older `emce-toolbox-agy` plugin, if you
   have it:

   ```sh
   agy plugin install https://github.com/mchambliss/emce-toolbox/tree/antigravity
   ```

2. Start a new session.
3. Check the reviews: ask it to run `review-check claude`. It prints `ok`, or a line
   that says what's missing.

To update, run the install command again.

## Install in Codex

You need:

- Codex 0.177.1 or later, signed in with `codex login`.
- For Claude's reviews, `claude`, signed in with a subscription. For Gemini's, which
  run only when you ask, `agy`, signed in.
- For parallel sessions, the Codex desktop app.

1. Install the plugin:

   ```sh
   codex plugin marketplace add mchambliss/emce-toolbox --ref codex-plugin
   codex plugin add emce-toolbox@emce-toolbox
   ```

2. **Trust the plugin's four hooks,** in the desktop app under Settings, then Hooks,
   or with `/hooks` in the CLI. Until you do, sessions start without the plugin's
   rules.
3. Start a session, and ask it to run `review-check claude`. The first time, it fails
   and prints a command. Run that command in a shell, not in the session. It installs
   the rules that let the plugin's git commands and scripts run outside Codex's
   sandbox. Its path depends on your install, so it can't be given here.
4. Start a new session, since Codex loads rules only when a session starts.

To update:

```sh
codex plugin marketplace upgrade emce-toolbox
codex plugin add emce-toolbox@emce-toolbox
```

Then trust the hooks again, since a new version changes them, and start a new
session. The rules keep working across updates. If a version needs different ones,
`review-check claude` fails and prints the command that installs them.

## A third reviewer

Ask for Codex reviews in Claude Code or Antigravity, or for Gemini reviews in Codex.
For the rest of the session, that model reviews every spec and wave outline too.

- Codex reviews need the Codex CLI, signed in with `codex login`. To check, ask the
  agent to run `review-check codex`.
- Gemini reviews in Codex need `agy`, signed in. To check, ask it to run
  `review-check gemini`.

## Parallel sessions

For a large plan, several sessions can build at once, each on its own stream of the
work, while a coordinator session runs them.

1. **Ask for a parallel plan.** It writes a spec cut into streams, for you to approve,
   and ends the session there.
2. **Start a coordinator** in your main checkout, and ask it to run the approved
   plan. It checks the setup, then sends you one message with its questions and the
   first wave's streams.
3. **Give it your go.** That covers every wave: merging each stream into your main
   branch, and approving the outlines that streams write before they build. Say so
   if you want to see a wave or a stream first.

The coordinator won't start a wave once you've used 80% of your weekly limit, unless
you tell it to.

| Working in | Streams run as |
|---|---|
| Claude Code | Sessions in the Claude desktop app. Turn on Remote Control to get its notifications on your phone |
| Antigravity | Subagents, so no desktop app is needed. Your phone hears nothing until every stream has stopped |
| Codex | Chats in the Codex desktop app, and only there. At kickoff, the coordinator asks for leave to create them and message them |

## Where things live

- **Specs** are in `docs/specs/`, committed to your repository.
- **Build progress** is in `.toolbox/`, which git ignores. To resume a build in a new
  session, start that session in your main checkout. From another worktree, it won't
  find the build.

## What's inside

How the pieces fit together:

- **Every session starts with a short rulebook,** of about 7,000 characters: how to
  route requests, when to stop and ask, testing habits, and the quality standard.
  Your own instructions win where they differ.
- **A request starts a skill.** The skill reads each later step only when it gets
  there, so the rest costs no context until it's needed.
- **Contracts say what each output must be,** such as a spec or a review finding.
  Whoever writes an output gets its contract, and a reviewer judges only against a
  contract or the spec.
- **Agents and reviewers start with what they need.** The builder and reviewer
  agents get their startup text when they start, and `review-prep` fills each review
  prompt with the contracts it's judged by.

The installed plugin holds:

| Part | What it's for |
|---|---|
| `rules.md`, `habits.md` | The rulebook and the testing habits that every session starts with |
| `contracts/` | What each output must be: the quality standard for code and tests, specs, review findings, the build's ledger, and parallel plans |
| `harness/` | What each harness needs: the models agents use, plain shell commands, and the reviewers' sandbox. In Antigravity and Codex, also how to work in a worktree |
| `skills/` | The five procedures a request starts: `brainstorm`, `build`, `diagnose`, `foundations` and `machine-cleanup` |
| `steps/` | Later stages, read when a task gets there: reviews, handling findings, the full check, the closing report and merging. Also parallel sessions and the third reviewer |
| `templates/` | The review prompts, and the documents that parallel sessions share |
| `agents/` | The builder and the reviewer. In Claude Code, each sets its own model, effort and tools. In Antigravity, its tools |
| `hooks/` | In Claude Code and Codex, gives each session and agent its startup text, runs `disk-check` at the start of a new session, and after a compaction tells the agent what to read again, such as an unfinished build's skill and spec. In Antigravity, runs `disk-check` at the start of a new session and handles recovery after a compaction |
| `rules/` | In Antigravity only: `rules/AGENTS.md` gives each session and agent its startup text |
| `bin/` | The scripts. `build-status` finds unfinished builds, `disk-check` checks free disk space at session start, and `review-prep` writes a review's prompt. `review-check` checks what a reviewer needs: the auto mode rules in Claude Code, Codex's rules and the reviewer in Codex, and the reviewer in Antigravity. `agy-review` and `claude-review` run the outside reviewers in their sandbox. In Codex, `codex-rules` prints the rules its install step asks for |
| `lib/` | Code that the scripts and hooks share |

## Contributing

The plugins are built from this repository, all from one source. Change them here,
not in an installed copy, which the next update replaces.

Run the offline tests, with Python 3.14 or later:

```sh
bash tests/emce-toolbox.test.sh
```

To try your changes in Claude Code, for one session:

```sh
/path/to/emce-toolbox/tools/build claude-code
claude --plugin-dir /path/to/emce-toolbox/.build/claude-code
```

To try them in Antigravity, which replaces the installed plugin:

```sh
/path/to/emce-toolbox/tools/build antigravity
agy plugin install /path/to/emce-toolbox/.build/antigravity
```

[AGENTS.md](AGENTS.md) has the rest: where each file goes, every test command, how to
release, and the rules for writing the plugin's text.

## License

MIT, in [LICENSE](LICENSE).
