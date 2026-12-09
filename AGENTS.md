# emce-toolbox

A Claude Code plugin for design, build and review. Its product is text that
agents read. Every word costs context in each session that loads it.

## Writing the plugin's text

- Say each thing once, in one file. `rules.md` holds short rules and triggers.
  A skill or steps file holds the procedure for one moment.
- Keep only what is true for any project. Name no kind of app, test system,
  language, CI service or outside infrastructure.
- Prefer lists and tables to paragraphs.
- Put text where it is used. Avoid pointers to another section or file.
- Add text for a case only when it is likely, or costly to get wrong. An agent
  can work out the rest. Decline review findings that ask for more.
- A procedure that is an algorithm goes in a script with tests, not in prose.
- An optional feature loads only when the owner asks for it. It is never
  offered, and `rules.md` holds no more than its trigger.
- Write no text for upgrades or other passing states.
- Dry-run every command before it goes into the text.
- `rules.md` and `habits.md` share a size budget, which
  `test_startup_text_budget` enforces. Raise it only on the owner's word.

## Tests

| To | Run |
|---|---|
| Run the offline tests | `bash tests/emce-toolbox.test.sh` |
| Run one area, such as `manifest` | `bash tests/emce-toolbox.test.sh <area>` |
| Check the manifests | `claude plugin validate .` |
| Check that Gemini's sandbox holds, on the owner's Antigravity account | `tests/live-smoke.sh` |
| Check requests, agents and compaction in real sessions, on the owner's Claude account | `tests/scenarios.sh` |
| Run part of that: `requests`, one request such as `bug`, `agents` or `compaction` | `tests/scenarios.sh --scenario <name>` |
| Change how often each runs, or how many sessions run at once | `tests/scenarios.sh --runs <n> --jobs <n>` |

Only the owner, or a session running a build that calls for them, runs
`tests/live-smoke.sh` and `tests/scenarios.sh`.

Scripts must run on macOS bash 3.2 and on Linux. Run the tests on both. On
Linux they need `git`, `jq` and `perl`.

Tests pin interface text: commands, paths, file names and ledger lines. They
don't pin prose.

## Releases

Raise `version` in `.claude-plugin/plugin.json` with each release, or installed
copies don't update.
