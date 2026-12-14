# The own reviewer's report goes on disk

Status: approved 2026-12-14

## What

The plugin's own reviewer writes its report to a file that the lead names, beside
the review's prompt, and replies with only its verdict and that file's path. Each
group's review gets a folder of its own, so no two reviews that run at the same
time share a report's path.

## Why

- In two streams of a parallel build in Antigravity, the session compacted just
  as both reviews of an outline arrived. The outside reviewer's report was in
  `outside-1.md` and survived. The own reviewer's was only in the conversation
  and was lost. Both streams wrote scripts to scrape the harness's private
  transcripts, and both scripts failed once before they recovered it.
- A rule for the lead to save the report itself would run only after the report
  arrives, which is when that compaction struck.

## Decisions

The owner agreed to D1 on 2026-12-14. The rest are the author's calls.

1. **The reviewer writes its own report,** with the harness's tool for writing a
   file: Claude Code's Write, by dropping it from `disallowedTools`, where Edit,
   NotebookEdit and Agent stay; Antigravity's `write_file`, by adding it to the
   reviewer's tools. Codex gives the plugin's agents no tool list, and changes
   nothing. "Write only your report" is a rule, like "change no tracked file"
   today. The reviewer can already write with its shell in every harness, so a
   lock on its tool for writing a file would add little.
2. **The lead names the path** once, at the end of each message that starts or
   resumes the own reviewer: `Write your report to <folder>/own-<round>.md.` It
   follows `Read <file> and follow it.` where the message names a file, and the
   fixes and findings of a group's later round, which has none. `<folder>` is the
   folder of the review's prompt. `<round>` is the round under review, also for a
   fresh reviewer started in a later round. The reviewer's last message is its
   verdict and that path. When it can't write the file, its last message is the
   report, as today. Antigravity's agents send their last message to their
   parent, so its `[report]` fill says that, for the builder too.
3. **A group's prompt moves into a folder of its own:**
   `.toolbox/<name>/group-<n>/review-group.md`, in place of
   `.toolbox/<name>/review-group-<n>.md`. Groups that run at the same time are
   reviewed at the same time, and would otherwise share `own-1.md`. A branch
   review keeps the ledger's folder, and spec and tree reviews keep theirs.
4. **A reviewer never writes over a report.** Not every harness's tool for
   writing a file will replace one it hasn't read. So when `review-prep` writes
   a prompt, it removes the `own-*.md` files in the prompt's folder, which an
   earlier review left there. That happens when the fix review at Finish follows
   the branch review, when a stream's follow-up follows another review in its
   folder, and when a revised outline or a tree is reviewed again. The ledger, or
   a later round's `review-<round>.md`, holds what came of those reports. A fresh
   reviewer that a later round starts with a new prompt removes the earlier
   rounds' reports too, which that round's file already carries.
5. **The ledger's `Review` lines don't change.** They name the reviewer's agent
   id, which a later round resumes.
6. **If Codex's reviewer can't write its file** in the owner's run, its reply
   holds the report, as D2's fallback says, so reviews keep working. The build
   then stops for the owner's call on naming an agent type in Codex's Subagents
   rule. A passing run proves only the type that run's session picked, which
   its `SPAWN reviewer` line shows, and a later session may pick another. So
   once a run shows a type that writes, a follow-up names that type in Codex's
   Subagents rule.

## Outside facts

| Fact | Source | Checked |
|---|---|---|
| In Claude Code, `disallowedTools` in an agent's frontmatter removes each tool it names from the agent. An entry with a specifier, such as `Bash(git push *)`, removes the whole tool, so a tool can't be limited to some paths there | [Create custom subagents](https://code.claude.com/docs/en/sub-agents) | 2026-12-14 |
| Claude Code's Write refuses to write over a file the session hasn't read. Reports say some later versions relax this for some models. Whether Codex's and Antigravity's tools write over a file isn't documented | Claude Code's own Write tool description, read in a session on 2026-12-14 | 2026-12-14. Codex and Antigravity: unverified, so D4 makes the answer not matter |
| An Antigravity agent's `tools` may list `write_file`: the plugin's builder does, and `agy plugin validate --strict .build/antigravity` passes | `gaps.toml`, `[builder-settings]`; the validator | 2026-12-14 |
| The agents scenario's judges fail a reviewer that can write a file: Claude Code's lists Write among what the reviewer lacks, and Antigravity's lists `write_file`. The offline tests of both judges pin that | `judge_agent` in `tests/harness-claude-code.sh` and `tests/harness-antigravity.sh`; `tests/test-scenarios.sh` | 2026-12-14 |
| A Codex subagent inherits the parent session's sandbox, so it can write in the working tree when the session can. The plugin gives Codex's agents no tool list | [Codex subagents](https://developers.openai.com/codex/subagents); `gaps.toml`, `[reviewer-settings]` | 2026-12-14 |
| Codex has the agent types `default`, `worker` and `explorer`, and the plugin's Subagents rule names none. The docs don't say whether a type limits writing | [Codex subagents](https://developers.openai.com/codex/subagents) | unverified: a question for the owner, which the owner's Codex agents run settles |

## Build outline

**Size:** Small, 4 tasks.

### Shape

- **The reviewer agent,** `shared/agents/reviewer.md`: writes its report, in the
  form its prompt gives, to the file its message names, and writes nothing else.
  That file is the one exception to its prompt's "change nothing", which stays,
  since the outside reviewer gets the same prompt. Its last message is its
  verdict and that path. Tasks 1.2 and 1.3.
- **The report file,** `<folder>/own-<round>.md`: the reviewer writes it, and the
  lead reads it, as it reads `outside-<round>.md`. Tasks 1.2, 1.3 and 1.4.
- **The rule** that each message starting or resuming the own reviewer names the
  report's path lives where each such message is written: `steps/review.md`,
  `skills/build/SKILL.md` and `templates/coordination.md`. Task 1.4.
- **The folder of a group's review,** made by `review-prep group`. Tasks 1.1 and
  1.4.
- Tests make repositories in a temporary folder, as `tests/test-review-prep.sh`
  and `tests/test-git-steps.sh` do today. The agents scenario runs each harness
  on the owner's account.

### Groups

**Group 1: the reviewer's report on disk.** One builder: each task needs the one
before it.

| Task | Change | Files |
|---|---|---|
| 1.1 | `review-prep group` writes its prompt to `.toolbox/<name>/group-<n>/review-group.md`, and prints that path. Every kind of `review-prep` removes the `own-*.md` files in the folder of the prompt it writes, and nothing else there | `shared/bin/review-prep`, `tests/test-review-prep.sh`, `tests/test-git-steps.sh` |
| 1.2 | The reviewer writes its report to the file its message names and replies with its verdict and the path, or with the report when it can't write the file. Its file says that the report is the one exception to its prompt's "change nothing". Claude Code's reviewer may use Write, and Antigravity's has `write_file`. Both harnesses' scenario judges move that tool from what the reviewer lacks to what it has. Antigravity's `[report]` fill, which the builder shares, sends the last message instead of the report. A test pins the tools of Antigravity's built reviewer | `shared/agents/reviewer.md`, `gaps.toml`, `tests/test-hooks.sh`, `tests/test-antigravity-hooks.sh`, `tests/harness-claude-code.sh`, `tests/harness-antigravity.sh`, `tests/test-scenarios.sh` |
| 1.3 | Each harness's agents scenario tells the reviewer to write its report to a path in the project, and its judge fails when that file is missing or empty. The reviewer's reply is then only its verdict and the path, so Antigravity's judge reads the reviewer's `TOOLS:` and `HEADINGS:` lines from that file, and Codex's reads its `HEADINGS:` line there. The scenario makes `.toolbox/agents` first, as `review-prep` makes a review's folder. Codex's prompt no longer asks the session for the reviewer's `HEADINGS:` line, and Antigravity's judge also checks that the reviewer's `send_message` names the report's path | `tests/harness-claude-code.sh`, `tests/harness-antigravity.sh`, `tests/harness-codex.sh`, `tests/test-scenarios.sh` |
| 1.4 | Every message that starts or resumes the own reviewer names `<folder>/own-<round>.md`, and the lead reads the report there: a review's first and later rounds, a group's first and later rounds, the fix review at Finish, and a stream's follow-up. A test pins that each such message names `own-1.md` in a first round, the fix review and a follow-up, and `own-<round>.md` in a later round. The build skill says what `<folder>` is before it first uses it | `shared/steps/review.md`, `shared/skills/build/SKILL.md`, `shared/templates/coordination.md`, `tests/test-git-steps.sh` |

### Marked risks

- 1.1, concurrency: two groups reviewed at the same time must never write the
  same report.
- 1.1, data loss: the branch review's folder is the ledger's, so removing the
  old reports must never touch the ledger or the outside reviewer's reports.

### Checks

| Requirement | Check | Who runs it |
|---|---|---|
| A group's prompt is in its own folder | `tests/test-review-prep.sh`: groups 1 and 2 of one ledger print prompts in `group-1/` and `group-2/` | A test |
| The reviewer may write in Claude Code and Antigravity, and nothing else in its settings changes | `tests/test-hooks.sh` pins Claude Code's reviewer settings, and `tests/test-antigravity-hooks.sh` Antigravity's reviewer tools. `tests/test-scenarios.sh` pins that each harness's judge passes a reviewer with Write or `write_file`, and fails one with Edit or `edit_file` | A test |
| The reviewer writes the named file in each harness | The agents scenario of each harness | An agent run, by the owner: `tests/scenarios.sh --scenario agents`, then with `--harness antigravity` and `--harness codex` |
| The lead names the path and reads the report there | `tests/test-git-steps.sh` pins that each message starting or resuming the own reviewer names `own-1.md` or `own-<round>.md`, as its round is. The branch review reads the rest against D2 | A test, and the branch review |

**Finished:** every task done, the offline tests pass on macOS and Linux, both
validators pass, and the owner's agents runs pass in all three harnesses.

### Exact values

- Report: `own-<round>.md`, in the folder of the review's prompt. Rounds count
  from 1.
- A group's prompt: `.toolbox/<name>/group-<n>/review-group.md`.
- What `review-prep` removes: `own-*.md` in the folder of the prompt it writes.
- The agents scenario's report: `.toolbox/agents/own-1.md`, in the project.
- Claude Code's reviewer: `disallowedTools: Agent, Edit, NotebookEdit`.
- Antigravity's reviewer tools: those it has now, plus `write_file`.
- Antigravity's `[report]` fill: ``Send your last message to your parent with `send_message`.``

### Inputs most likely to break it

| Input | Test |
|---|---|
| Groups 1 and 2 reviewed at the same time | `tests/test-review-prep.sh`: their prompts are in different folders |
| A group's second round, with a fresh reviewer because the first is gone | The message names `own-2.md` in the group's folder. Read in the branch review |
| A reviewer that can't write the file | Its reply is the report. Read in the branch review |
| A review in the ledger's folder, which holds an earlier review's `own-1.md` and `own-2.md` | `tests/test-review-prep.sh`: once `review-prep` has run, the folder holds no `own-*.md`, and the ledger and `outside-*.md` are untouched |
