---
name: brainstorm
description: Use for a large effort, a new feature or a high-level idea, before any code is written, even when the request ends with "just dive in". It covers the questions, the approaches and the spec to approve.
---

# From an idea to an approved spec

Build nothing before the owner approves the spec. Spikes are the exception.

1. **Read first.** Read the project and whatever the owner pointed at. Never ask
   what they already answer.
2. **Ask one question at a time,** and only what would change the result. Ask
   openly until the why is clear. After that, give options with your pick.
3. **Check the facts.** List every outside claim that a decision would rest on.
   Check each with a live web search, or at its source, before you offer an
   approach built on it. Training data never counts as a check. Do the same for
   any claim you add later.
4. **Offer two or three approaches,** with a recommendation. The owner picks. If
   only one makes sense, say so and why.
5. **Say how big it is,** in plain words, from the table below. If it turns out to
   be a fast lane change, say so and make it that way, with no spec.
6. **Write the spec** at `docs/specs/<date>-<topic>.md`, with the line
   `Status: draft`. Commit only that file.
7. **Run spikes** on the riskiest assumptions. They are throwaway and need no
   approval. Put the results in the spec.
8. **Have it reviewed** when its size calls for it. Read
   `${CLAUDE_PLUGIN_ROOT}/steps/review.md` and follow it.
9. **Hand it over.** Link the spec and ask for approval. List:
   - requirements the owner didn't ask for, and your own calls;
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

**Small,** about half a page: status, what, why, the decisions, the outside facts
and the build outline.

**Full:**

- status, intent and why, goals, non-goals, anti-goals and constraints. An
  anti-goal is a way it would have failed even if it works;
- the approaches, with the one picked and why;
- the design, including each interface that other work might need;
- your own calls, kept apart from the owner's decisions;
- the outside facts;
- what is left to the builder;
- the build outline.

**Outside facts** are a table: the fact, a link or command that shows it, and the
date you checked it. One that can't be checked says `unverified`, and becomes a
spike or a question for the owner. With none, the section says so.

**The build outline** is about a page:

- its size;
- the shape, before the tasks:
  - each piece that two or more tasks need, such as a helper, a timer or a test
    fake: its home, its signature and the tasks that use it. The first group
    builds these;
  - each new rule or decision, and the layer the project's architecture gives it.
    A shortcut across that line is the owner's decision;
  - each large file a task would add to, and where the new code goes instead;
  - how tests will control time, input and outside services, and where that lives;
- the groups of tasks, in order, with the files each touches. Number tasks
  `<group>.<task>`. A task is one behavior that a reviewer could accept or reject
  on its own. A group is tasks that share code, not tasks of the same kind.
  Keep a task with a marked risk out of a group of routine tasks;
- the marked risks, by task;
- how each requirement is checked, by the cheapest check that proves it, and what
  "finished" means;
- the exact values and limits that every builder must respect;
- the inputs most likely to break it, each with its test.

The outline gives names, signatures and homes. It never gives a function's body or
the steps to write it.

If the project has no quick way to run one test, or no CI that runs the same
commands, load the `emce-toolbox:foundations` skill while you write. The first
group sets that up, or the spec says why not.
