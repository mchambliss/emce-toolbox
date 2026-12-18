## The form of a spec

A spec is the shortest that meets its requirements. It says each thing once: it
points at a doc it builds on instead of quoting it, and its tasks don't repeat
the design or the shape.

| Size | Form |
|---|---|
| Small: up to 5 tasks | The small form |
| Medium: up to about 12 tasks | The full form |
| Larger | The full form, built in waves |

**One branch, one review.** A build has one branch, and its review reads in full
every test file the build adds or changes. Keep each build, and so each wave, small
enough for that, counting the whole length of each file. Work too big for it is
Larger, however few its tasks, as work across several subsystems often is. Never
put it on one branch to save a wave.

**Waves.** The spec covers the whole design and says roughly what each wave
builds. A wave that one session builds is at most Medium. Only the next wave has
a full outline, or, in a parallel plan the owner asked for, a full cut into
streams.

**A spec in waves** is a main file, `docs/specs/<date>-<topic>.md`, and its
parts, in the folder of that path without `.md`. How to split it, and the form of
each file, is the writer's call.

- The main file holds what every wave needs, such as the intent, the goals, the
  owner's decisions, the rules every wave follows and the shared values. It
  names each part by its path from the top of the working tree, with what the
  part holds.
- A part holds what only some waves or streams need, such as a wave's cut, the
  outside facts, an area of the design or a shared unit.

**A wave's outline** is a file of its own in `docs/build/outlines/`, never in the
folder of parts. A stream's is in the streams contract. When one session builds
the waves, it is `docs/build/outlines/<spec name>-wave-<n>.md`, where
`<spec name>` is the main file's name without `.md`. It starts with these lines,
where paths are from the top of the working tree:

```text
# Outline: wave <n>
Spec: <the main file's path>
Relies on:
- <path>
- <path>
Status: draft
Where this outline and the spec differ, the spec governs.
```

Every wave's outline:

- lists under `Relies on:` each file its tasks rely on, such as a part or another
  outline, one `- <path>` line each, with no line between them. With none, the
  list is the one line `Relies on: none`. Its builders and code reviewers read
  only the outline, the main file and those files;
- holds the build outline, its own calls and the outside facts they rest on. It
  restates nothing of the spec;
- starts each of its sections with a `## ` heading, which ends its first lines;
- is never deleted. It is its build's record.

**Once waves have landed,** and before the next wave's outline is written, the
spec drops what only landed waves used. A wave has landed once its every build
has, or once the next wave is stacked on it. A file that an open build relies on
never leaves.

- A summary in the main file replaces a landed wave's cut, or sums up its
  outline.
- A shared unit or value goes once every wave or stream that used it has landed.
- An outside fact stays while a decision in the spec rests on it.
- The owner's decisions stay, and so does anything a later wave uses. Git and
  the code hold the rest.

In a parallel build, the coordinator does this at a pause. In one session, the
lead does it at Finish, for the waves before this one. This wave's build hasn't
landed yet, so what it relies on stays until the next Finish.

**Status lines.** A spec starts at `Status: draft`. It reads
`Status: approved <date>` once the owner approves it, or `Status: dive in <date>`
when the owner waived approval. Either one covers the whole plan, every wave of it.
A wave's outline has a status line of its own. When one session builds the waves:

- the first wave's changes with the spec's;
- a later wave's changes to the spec's words, with that day's date, once its review
  leaves no `critical` open. Its author changes it, without asking the owner;
- one that goes beyond the spec, has a `critical` open, or is one the owner asked to
  see first stays at `draft` until they approve it.

**Small:** status, what, why, the decisions, the outside facts and the build
outline.

**Full:**

- status, intent and why, goals, non-goals, anti-goals and constraints. An
  anti-goal is a way it would have failed even if it works;
- the approach picked, and why;
- the design. It says how the relevant code is divided today, and how the work
  changes it. On a new project, it lays out the initial architecture for the
  product. The units themselves, with their interfaces, go in the outline's
  shape, which both forms have;
- the author's own calls, kept apart from the owner's decisions;
- the outside facts;
- what is left to the builder;
- the build outline, which a spec in waves holds in each wave's outline instead.

**In both forms:**

- Every requirement has one reading. A builder never has to guess where a wrong
  guess would change the result, and no two sections contradict each other.
- Each choice about an interface, a dependency, a data format or a migration is
  a stated decision.
- No placeholders, such as TBD, TODO, "handle appropriately" or "as needed".
- A table's cell, here and in an outline, holds a phrase or a few sentences,
  never paragraphs.
- A plan that breaks the standard is a shortcut.
- A spec never orders the project's full check for a task, a group, a stream or
  a wave, unless a task builds it. The build runs it itself.
- Independent subsystems get specs of their own.

**Outside facts** are a table: the fact, a link or command that shows it, and
the date it was checked. It holds every fact a decision rests on, such as
versions, APIs, platform capabilities and limits. One that can't be checked
says `unverified`, and becomes a spike or a question for the owner. With none,
the section says so.

**The build outline:**

- its size;
- the shape, before the tasks:
  - each unit the work adds or extracts, with its responsibility, its interface,
    its home and the tasks that use it. The first group builds the shared ones;
  - each data format that two tasks share, such as a file or a message, with its
    home and the tasks that use it;
  - each new rule, and the unit that owns it;
  - each file a task changes that has grown unwieldy, and how it splits;
  - the code the work touches that is copied or tangled, and the extraction that
    fixes it, with a unit for the whole of each copy, where the work warrants
    one;
  - how tests control time, input and outside services, and where that lives;
- the groups of tasks, in order, with the files each touches. Tasks are numbered
  `<group>.<task>`. A task is one change that a reviewer could accept or reject
  alone. A refactor and a behavior change are separate tasks. Every requirement
  reaches a task, and every task traces to a requirement. A group is tasks that
  share code, not tasks of the same kind. Each group fits one builder and one
  review, and builds and passes its checks without needing a later group. The
  outline calls no group or task routine: whoever builds it judges that from the
  tasks themselves;
- the marked risks, by task. A task is marked for a risk of data loss, a
  security hole or a concurrency bug, and for no other;
- how each requirement is checked, by the cheapest check that proves it, and who
  runs that check: a test, an agent run, or a person, as a hand check. Then what
  "finished" means;
- the exact values and limits that every builder must respect;
- the inputs most likely to break it, each with its test.

When the project has no quick way to run one test, or no CI that runs the same
commands, the first group sets that up, or the spec says why not.

The outline gives names, interfaces and homes. It never gives a function's body,
the steps to write one, or a copy of the code it builds on.
