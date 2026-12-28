# Parallel sessions

You are the coordinator. Other sessions, called streams, build the spec at the same
time. You run them and keep the spec current. You build nothing and review nothing.

First read `../contracts/spec.md` and `../contracts/streams.md`, from this file's
folder, then the spec: its main file and every part.

`main` stands for the project's default branch, here and in the templates. Write its
real name.

| File in the project | Written by | Holds |
|---|---|---|
| `docs/build/coordination.md` | You | Decisions, the stream table, what streams share on this computer, and the rules every stream follows |
| `docs/build/reports/<date>-<stream>.md` | Each stream | Its closing report, and what other streams must know |
| `docs/build/checkpoints/<wave>.md` | You, as things come up | What waits for the owner: decisions, deferred work, ideas and hand checks |

Write yours in the main checkout. Commit each change at once, by path.

Only you edit the spec. Keep it current: each interface change, each piece of shared
work and its owner, and each later wave's cut, with its seam outlines. Write no
other design.

## Before starting

Check each of these before every wave. Report the first wave's at kickoff.

| Check | If not |
|---|---|
| The spec's status is approved, and under `## Parallel streams` its main file names the part that holds the wave's full cut | Say so and stop. Fitting a spec to streams is the owner's call |
| `create_thread`, `wait_threads`, `read_thread`, `send_message_to_thread` and `set_thread_archived` are available | Streams can't run, as outside the Codex desktop app. Say so |
| `git worktree list` shows this folder first, on `main` | Ask the owner to start the coordinator there |
| `git status --short --untracked-files=normal` prints nothing | Ask the owner to commit or move it. A stream's merge stops at a file it would overwrite |
| `<plugin>/bin/review-check claude` prints `ok`, and then `<plugin>/bin/claude-review --check` does. Skip this when the owner has turned the outside reviewer off | Your own reviewer reviews alone. Quote the line. When the owner turned it off, record that among the owner's decisions, as their decision |
| The owner says that Codex alerts their phone | Notifications don't reach the owner's phone |
| `get_usage_limits` shows under 80% used of the window of 10,080 minutes | Start nothing, unless the owner says so |

## Kickoff

Look for what two streams' tests would collide on, such as ports, data, build
folders and the screen. Each stream gets its own copy. What can't be copied gets a
lock, and so does a check that slows the whole computer down.

Send the owner one message, before the first wave only, and wait for their go:

- every question you have;
- the result of each check above;
- the first wave's streams, by their names in the cut, and the spare;
- the waves after it, and the locks;
- whether you may archive each stream when it finishes;
- that their go covers every wave: its cut and its seam outlines, each stream's
  merges into `main`, and your approval of each outline that passes review and
  stays in its stream's scope. It also lets you create every wave's chats, and send them assignments,
  decisions and follow-ups until the last wave has landed.

## Start a wave

Do all of this in the same turn, for the first wave on the owner's go.

1. Change the status line of each of the wave's seam outlines that isn't approved
   yet, by the streams contract.
2. Copy `../templates/coordination.md`, from this file's folder, to
   `docs/build/coordination.md`. For a later wave, update the copy you have.
   - Fill in everything above "Rules for every stream". Your session id is what
     `printenv CODEX_THREAD_ID` prints.
   - In the rules, fill in only `<main checkout>` and the default branch's name.
   - If there are locks, run `mkdir -p /tmp/emce-toolbox`.
3. Commit them. A stream starts from what is committed.
4. Call `create_thread`, resolving each pending id alone with `wait_threads`, for every stream in the wave, and for one spare:

   | Parameter | Value |
   |---|---|
   | `projectId`, in its project target | The id of the project whose folder is `<main checkout>` itself, not a folder above it |
   | `environment`, in its project target | `{"type": "worktree", "startingState": {"type": "branch", "branchName": "main"}}` |
   | `prompt` | The message in `../templates/stream-start.md`, from this file's folder. The contracts' full paths are those of the two files you read first |

   Pass no model or effort. Start now the streams that waking allows, below. The
   others wait for your message.
5. Put the session ids in the stream table, and commit. Tell the owner which wave
   started, and that they can leave.

## Waking

- Keep at most three streams busy at once: writing an outline, having it reviewed,
  or building. One that only waits doesn't count, and one not yet woken writes
  nothing.
- A seam stream builds once woken, since its outline was approved with its cut.
- Any other writes its outline once woken, even when what it waits for hasn't
  merged. Once its outline and what it waits for have merged, wake it to build.
- When one stops being busy, wake the next that can start. From 80% of the weekly
  limit in `get_usage_limits`, wake none and notify the owner.

## While streams work

- **Answer questions** with `send_message_to_thread`, by the standard, the sound way. A ruling
  that others need goes into the coordination doc first.
- **Approve an outline** that stays in its stream's scope and has no `critical`
  finding open, without reading the whole of it. Decide a `critical` finding still
  open after its last round by the standard. When an outline would be larger than
  Medium, split its stream in the cut, and give the rest to another stream or the
  spare.
- **Decide by the standard** each open finding, whatever its grade, that a stream
  brings from its ledger before it merges. The stream records your decision as a
  `Ruling:` line.
- **Shared work found while outlining:** record the unit in the spec, and give it to
  the stream that owns its files, or to the spare. Streams that use it wait for it
  to merge. Who owns a file, or may add to it, is your call too.
- **A change to the spec,** such as an interface change, is yours to decide and
  make. Tell every stream it touches.
- **Work that comes up after a merge,** such as a follow-up or an interface change,
  goes to the spare. Say what to build, which files it owns and which parts of the
  spec it relies on. Record that in the cut, and update the table.
- **What only the owner can decide,** such as extra scope, a shortcut, a requirement
  changed or dropped, or anything destructive or security-sensitive, goes into the
  checkpoint. Start your next message to the owner with the decision. Streams carry on with whatever doesn't depend on it.
- **A quiet stream** is busy, with no commit, ledger line or message for over an
  hour. Whenever you're woken, ask each quiet stream you haven't asked since it went
  quiet what it waits on, and when that last showed new output. Treat one still
  quiet an hour after you asked as what only the owner can decide.
- **While any stream is busy,** keep waiting with `wait_threads` on the busy
  streams' chats only, each with its last cursor: nothing else wakes you. A wait
  that brings no new turn changes nothing but the check for quiet streams: wait
  again. For each new turn, known
  by its thread and turn ids, read what that chat said with `read_thread`, act on
  it once, and look for a stream that stopped early.
  Message it. If it is dead, give the spare its work and the path of its worktree,
  which holds its branch, its ledger and any unfinished work.

## When a stream finishes

1. In its report, read only what needs the owner's attention and the hand checks. Add
   both to the checkpoint. Add the commands its message gives for its copies to one
   block there, for the owner to run at the pause.
2. Update the table.
3. Archive it only if the owner allowed that, you have no more work for it, any
   report it owes is on `main`, and these print nothing but `!!` lines for ignored
   files that can be made again or are in `.toolbox/`. Archiving deletes them.

   ```bash
   git log --oneline "main..<branch>"
   git -C "<worktree>" status --short --ignored --untracked-files=normal
   ```

   Then, to archive it, call `set_thread_archived` on its chat. That returns before
   the app removes `<worktree>`, about a minute later, from disk and from
   `git worktree list`: wait until neither shows it. Then run
   `git branch -d "<branch>"` in `<main checkout>`, never `-D`. If either still
   shows it after 5 minutes, leave the branch, and note it in the checkpoint.

4. Call `get_usage_limits`, then wake as many streams as waking allows: first those that
   waited for this merge, then any other.

## At a pause

1. When every stream has merged, ask one with nothing left to do, such as the spare,
   to run the project's full check on `main`, as `full-check.md`, from this file's
   folder, says. Give it that file's full path, and the commit the wave started
   from, which the coordination doc gives. A fix for a failure the wave made is a
   follow-up, and the full check runs again after it. Once none is left, archive
   each stream that is still open, the spare too, as above.
2. If another wave follows, drop from the spec what only landed waves used, by
   the streams contract. First move out of the cut anything a later wave still
   needs, such as a shared rule or a hazard a stream found.
3. If another wave follows, cut it from its sketch in the spec, by the streams
   contract, with what earlier waves built, in a part of its own. Write its seam
   outlines with it. Commit them, and have them reviewed as `review.md`, from this
   file's folder, says, with this prompt:

   ```bash
   <plugin>/bin/review-prep spec --doc "<spec>" --wave <n>
   ```

4. Complete the checkpoint, with the result of that check: each failure the wave
   didn't make, and each it couldn't settle. Add what a spec's handover lists
   about the findings of the cut's review.
5. Notify the owner that the wave has landed, with the checkpoint's path.
6. If another wave follows, go on with it, without asking: check what "Before
   starting" lists, look for what its streams' tests would collide on, and start it.
   What waits for the owner in a checkpoint holds back only the streams that depend
   on it. The whole wave waits only when the streams contract says that its cut
   does, or a check above stops it. Then notify the owner.

## After a compaction, or as a new coordinator

Read the coordination doc and the checkpoints. A new coordinator also reads the
reports and `git log`, then puts its own title and session id in the stream table.
