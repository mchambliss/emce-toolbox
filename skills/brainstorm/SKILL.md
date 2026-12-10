---
name: brainstorm
description: Use for a large effort, a new feature or a high-level idea, before any code is written, even when the request ends with "just dive in". It covers the questions, the approaches and the spec to approve.
---

# From an idea to an approved spec

Build nothing before the owner approves the spec. Spikes are the exception.

1. **Read first.** Read the project and whatever the owner pointed at, until you
   can explain how the relevant parts work today and what the change touches.
   Never ask what they already answer.
2. **Ask one question at a time,** and only what would change the result. Ask
   openly until intent, goals, non-goals, anti-goals and constraints are clear,
   and give no how before then. After that, give options with your pick.
   - Ask about platform, language, library and structure only when the owner
     wants to make those calls.
   - If the request is several independent projects, name them, agree on an
     order, and spec one at a time. Each delivers working, testable software on
     its own.
3. **Check the facts.** List every outside claim that a decision would rest on.
   Check each with a live web search, or at its source, before you offer an
   approach built on it. Training data never counts as a check. Do the same for
   any claim you add later.
4. **Weigh several approaches,** and drop any that fight the why or the
   constraints. Build on what the project already uses, and record each default
   you choose as your call. Offer the best two or three, with trade-offs and your
   pick, in a message of their own, before you write the spec. The owner picks.
   If only one makes sense, say so and why.
5. **Say how big it is,** in plain words, from the table below. If it turns out to
   be a fast lane change, say so and make it that way, with no spec.
6. **Write the spec** at `docs/specs/<date>-<topic>.md`, with the line
   `Status: draft`. Commit only that file.
7. **Run a spike** when a quick, throwaway prototype is the cheapest way to test
   feasibility or settle a direction. It needs no approval. Put the result in the
   spec.
8. **Have it reviewed** when its size calls for it. Read
   `${CLAUDE_PLUGIN_ROOT}/steps/review.md` and follow it.
9. **Hand it over.** Link the spec and ask for approval. List:
   - requirements the owner didn't ask for, and your own calls;
   - each shortcut the spec records as the owner's decision;
   - any fact still unverified;
   - each finding you declined or left open, with why;
   - which reviewers ran.
10. **On approval,** change the status to `Status: approved <date>`, commit, and
    load the `emce-toolbox:build` skill.

**After "just dive in",** do only steps 1, 3 and 6, with the small form and the line
`Status: dive in <date>`. Then load the `emce-toolbox:build` skill.

## Sizes

| Size | Spec | Spec review |
|---|---|---|
| Small: up to 5 tasks | The small form | Only if it marks a risk |
| Medium: up to about 12 tasks | The full form | Yes |
| Larger | The full form, built in waves | Yes, and again for each later wave's outline |

A marked risk is a risk of data loss, a security hole or a concurrency bug.

**Waves.** The spec covers the whole design and says roughly what each wave
builds. A wave is at most Medium, or at most Medium per session when the owner has
asked for parallel ones. Only the next wave has a full outline, with a status line
of its own. Approving the spec approves the first wave's outline too, so change both
lines.

## The form of a spec

Write the shortest spec the work needs to meet its requirements. Say each thing
once: point at a doc it builds on instead of quoting it, and don't repeat the
design or the shape in the tasks.

**Small:** status, what, why, the decisions, the outside facts and the build
outline.

**Full:**

- status, intent and why, goals, non-goals, anti-goals and constraints. An
  anti-goal is a way it would have failed even if it works;
- the approaches, with the one picked and why;
- the design. It says how the relevant code is divided today, and how the work
  changes it. On a new project, it lays out the initial architecture for the
  product. The units themselves, with their interfaces, go in the outline's
  shape, which both forms have;
- your own calls, kept apart from the owner's decisions;
- the outside facts;
- what is left to the builder;
- the build outline.

**Outside facts** are a table: the fact, a link or command that shows it, and the
date you checked it. One that can't be checked says `unverified`, and becomes a
spike or a question for the owner. With none, the section says so.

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
  - a plan that breaks the standard is a shortcut. Ask the owner, and record the
    decision in the spec;
- the groups of tasks, in order, with the files each touches. Number tasks
  `<group>.<task>`. A group is tasks that share code, not tasks of the same kind.
  Each group fits one builder and one review, and builds and passes its checks
  without needing a later group. Keep a task with a marked risk out of a group
  of routine tasks;
- the marked risks, by task;
- how each requirement is checked, by the cheapest check that proves it, and what
  "finished" means;
- the exact values and limits that every builder must respect;
- the inputs most likely to break it, each with its test.

The outline gives names, interfaces and homes. It never gives a function's body
or the steps to write one.

If the project has no quick way to run one test, or no CI that runs the same
commands, load the `emce-toolbox:foundations` skill while you write. The first
group sets that up, or the spec says why not.
