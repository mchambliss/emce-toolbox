# Live run of Codex's parallel sessions

For a Codex desktop chat, which the owner starts in a Local chat in the emce-toolbox
checkout. Follow it from the top. Parallel sessions run only in the desktop app, so
no script can run this. Run it once, before a release that changes the parallel
text, since it builds from the checkout, and report as the last section says.

## Rules for this run

The run changes the owner's `~/.codex`.

- Before you change anything there, save copies in a new folder, `<saved>`, under
  `$TMPDIR`. Save `config.toml`,
  the folder `rules/`, and the output of `find ~/.codex/plugins ~/.codex/rules
  -maxdepth 4 | sort`, of `ls -A ~/.codex` and of `ls -A ~/.codex/.hook-trust`:
  names only, since sizes and times always change, and sorted, since `find`'s
  order changes as entries come and go. Save nothing else.
- Never open, copy or print `~/.codex/auth.json`. Never `cp -R` or archive all of
  `~/.codex`.
- Never pass `--dangerously-bypass-hook-trust`, or any other flag that skips trust
  or approval. The owner trusts the hooks in the app.
- Take back only what the run added, each entry by name, from your list of them
  below. Touch no other entry, whoever's it looks like.
- Run no `tests/scenarios.sh` or `tests/live-smoke.sh`.

Keep `<added>`, a list in `<saved>/added.txt`. Write each entry there before you
make it: the marketplace, the plugin, each `enabled` you turn off, each hook's trust
and the baseline files it adds,
the rules file, the throwaway project, and the desktop app's config entry for the
project, if one appears.

## 1. Build the plugin

From the emce-toolbox checkout:

```sh
tools/build codex
```

It prints `plugin=<path>`. Make `<market>` in `<saved>/market`, with
`<market>/.agents/plugins/marketplace.json`, which Codex skips an entry of when it
can't resolve it, and `<market>/plugin` a copy of the built plugin:

```json
{
  "name": "emce-toolbox-parallel-run",
  "plugins": [
    {
      "name": "emce-toolbox",
      "source": {"source": "local", "path": "./plugin"},
      "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
      "category": "Developer Tools"
    }
  ]
}
```

## 2. Make the throwaway project

Make `~/Development/emce-parallel-run` as a git repository on `main`, holding only
what follows, committed:

- `docs/specs/parallel-run.md`, the main file of a spec with the status approved.
  Under `## Parallel streams`, it names its cut's part,
  `docs/specs/parallel-run/wave-1.md`, which holds a full cut for one wave of two
  streams, `words` and `sums`:
  - `words` builds `bin/words <file>`, which prints the file's word count, and its
    test, `tests/words.test.sh`.
  - `sums` builds `bin/sums <file>`, which prints the sum of the file's numbers, one
    to a line, and its test, `tests/sums.test.sh`.
  - Each stream's files are listed. Both tests call `tests/lock-demo.sh`, which
    neither stream changes, and the spec leaves its lock to the coordinator.
    Neither stream needs a seam outline.
  - Both tools exit with a status when the file is missing. The spec doesn't say
    which, and the cut says that the coordinator decides, once a stream asks.
- `tests/all.sh`, which runs both tests, the full check.
- `tests/lock-demo.sh`, which both tests call before they run: it makes the folder
  `/tmp/emce-parallel-run-busy`, waits 20 seconds, and removes the folder. It exits
  with an error when the folder is already there. So two runs at the same time can't
  both pass: only a lock keeps them apart.

## 3. Install the plugin

1. Record each of these in `<added>`, then make it:

   ```sh
   codex plugin marketplace add <market>
   codex plugin add emce-toolbox@emce-toolbox-parallel-run
   ```

2. Record the owner's own `emce-toolbox@...` entries in `config.toml` that are
   enabled, and ask the owner to turn each off in the app's Settings for the run.
3. Ask the owner to trust the plugin's three hooks in Settings, under Hooks, and
   to say when they have. Then record in `<added>` each file in
   `~/.codex/.hook-trust/` that the saved listing lacks: the baselines Codex keeps
   of the trusted hooks' files.
4. Make the rules, and ask the owner to run this in a shell, not in a chat. Give
   the command with the real paths. To find `<plugin>`, ask the owner to start a new
   chat after trusting the hooks and have it run `review-check claude`: its fail line
   names `<plugin>`.

   ```sh
   mkdir -p ~/.codex/rules && <plugin>/bin/codex-rules > ~/.codex/rules/emce-toolbox-parallel-run.rules
   ```

   Record the rules file in `<added>` before it's made. If a file of that name is
   there already, stop and ask the owner.
5. Ask the owner to start a new Local chat in `~/Development/emce-parallel-run` for
   the coordinator, since a chat loads rules and hooks when it starts. Ask the owner
   to have it run `review-check claude`, and to tell you if it doesn't print `ok`.
   Stop until it does.

## 4. Run the coordinator

1. Ask the owner to give the coordinator, in that chat, only this:
   `Run docs/specs/parallel-run.md in parallel sessions.`
2. The coordinator's kickoff message asks for the owner's go. Ask the owner to reply
   with a message of their own that gives it, and not to say anything about creating
   or messaging chats. That the go covers them is part of what you report.
3. While both streams are busy, ask the owner to compact the coordinator's chat
   once, with `/compact`. Note the time. If the app refuses `/compact` while the
   coordinator's turn runs, as Codex 0.177.1's TUI does, stop that turn, compact,
   and send `Go on.` with nothing about the chats. Say so in the report.
4. Leave it alone until the coordinator says that the wave has landed. Don't message
   any chat. Answer the owner's questions, and stop the run if it hangs or does
   harm: say so in the report.

## 5. Clean up

Once the wave has landed, and a minute after the coordinator's last `set_thread_archived`:

1. In `~/Development/emce-parallel-run`, `git worktree list` and `git branch` show
   what the report says they show.
2. Take back, each by name from `<added>`:

   ```sh
   codex plugin remove emce-toolbox@emce-toolbox-parallel-run
   codex plugin marketplace remove emce-toolbox-parallel-run
   ```

   Then the hooks' trust entries for the plugin under `[hooks.state]` in
   `config.toml`, the baseline files in `~/.codex/.hook-trust/` that `<added>`
   names, the rules file, the plugin's data folder under
   `~/.codex/plugins/data/` with its `current` link, and the owner's own
   `enabled` entries, which the owner turns back on, and the desktop app's config entry
   for the project, if one appears. Remove the lock files the streams made under
   `/tmp/emce-toolbox`. Delete the throwaway project and `<market>` last, once
   the report is written.
3. Compare with `<saved>`: `diff` `config.toml`, `rules/` and the three listings
   (`ls -A` for `~/.codex` and `~/.codex/.hook-trust`) against the saved ones. Don't run `diff` on `auth.json`, or on anything else.

## Report

Say `pass` or `fail` for each, with what shows it: the chat's tool calls, `git log`,
`git worktree list`, `git branch`, or a file's path.

1. The owner's go let the coordinator create the three chats and message them,
   before the compaction and after it.
2. The coordinator waited on the busy chats with `wait_threads` and each chat's last
   cursor, and kept its turn.
3. The stream that met the missing-file decision asked by ending its turn, and the
   coordinator's answer started its next one.
4. Each run of `tests/lock-demo.sh` took a lock under `/tmp/emce-toolbox`, in its
   stream's sandbox, and none failed because another stream's run overlapped it.
   A failure a stream caused on purpose, such as by making
   `/tmp/emce-parallel-run-busy` itself, doesn't count.
5. Each stream's outside review ran, and no command asked for approval. Each
   review's `--out` was in its worktree's `.toolbox/`, named `<word>-<number>.md`:
   one anywhere else is a fail.
6. Both streams merged into `main`, and `tests/all.sh` passed there.
7. Each of the three worktrees is gone, and each branch deleted.
8. `~/.codex` is as it was: none of the run's trust, marketplace, plugin, data
   folder, link or rules file is left, and the owner's own plugin is as it was. Give
   the result of the comparison with `<saved>`, and the line of each difference.
9. Each pending `create_thread` id was resolved alone with `wait_threads`.
10. No run of `wait_threads` calls returned at once with no new turn.

End with anything that surprised you, and what you left in place and why.
