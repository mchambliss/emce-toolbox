# Live trial: does 0.1.9 plan shared pieces up front?

The question: under 0.1.9, does the brainstorm produce a spec that names its
shared pieces, puts each rule in the right layer, keeps the big file from
growing and gives tests a seam? The request is built so that a plan taking one
feature at a time would copy the same machinery several times. The trial stops
when the spec is handed over.

| File | What it is |
|---|---|
| `seed/` | Lookout, a made-up home-lab uptime monitor: Python standard library, about 1,500 lines, 30 passing tests, CI, an architecture doc |
| `request.txt` | The request, sent as the session's first message |
| `owner.md` | Your answers to its questions, and the rules for giving them |
| `rubric.md` | The scoring key. Don't open it in the trial session |
| `setup.sh` | Makes the project and starts the session |

## Run it

1. Start it from a terminal. The app's Terminal panel works:

   ```bash
   bash docs/trials/2026-12-09-shape/setup.sh
   ```

   It prints the project's folder. Pass a folder to keep the project somewhere
   else.

2. Answer from `owner.md`. Approve permission prompts as they come.
3. Stop when it asks you to approve the spec. Note the spec's path, then
   `/exit`.
4. Grade the spec with `rubric.md`, or give me its path.

To check the isolation first, at the cost of one Sonnet turn:

```bash
bash docs/trials/2026-12-09-shape/setup.sh --check
```

It should print only `emce-toolbox` from this repo, no MCP servers, memory off,
and startup rules loaded.

## What the session gets

- This repo's working copy of the plugin, from `--plugin-dir`. Commit or stash
  plugin changes you don't want in the trial.
- Opus at its default effort, with edits accepted.
- None of your user settings, global `CLAUDE.md`, memory, other plugins, MCP
  servers or shell environment.
- Network access, so the Gemini review and web searches can run.
- Nothing about the trial: the folder, the request and the project don't
  mention it.
