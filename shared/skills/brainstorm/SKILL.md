---
name: brainstorm
description: Use for a large effort, a new feature or a high-level idea, before any code is written, even when the request ends with "just dive in". It covers the questions, the approaches and the spec to approve.
---

# From an idea to an approved spec

Build nothing until the owner approves the spec or waives approval. Spikes are
the exception.

Read `${CLAUDE_PLUGIN_ROOT}/contracts/spec.md` first, after "just dive in" too.
It gives the sizes and the form of a spec. When the owner asks for a parallel
plan, read `${CLAUDE_PLUGIN_ROOT}/contracts/streams.md` beside it.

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
   approach built on it. Do the same for any claim you add later. When a quick,
   throwaway prototype is the cheapest check of feasibility or of a direction, run
   one. It needs no approval, and its result goes in the spec.
4. **Weigh several approaches,** and drop any that fight the why or the
   constraints. Build on what the project already uses, and record each default
   you choose as your call. Offer the best two or three, with trade-offs and your
   pick, in a message of their own, before you write the spec. The owner picks.
   If only one makes sense, say so and why. Ask the owner before you plan a
   shortcut.
5. **Say how big it is,** in plain words, by the sizes in the contract. If it
   turns out to be a fast lane change, say so and make it that way, with no spec.
6. **Write the spec** when the owner tells you to. An answer to a question is
   not that, nor is a pick. Until then, ask what's still open, not whether to
   write. Write it at `docs/specs/<date>-<topic>.md`, with the line
   `Status: draft`. A spec built in waves is that main file and its parts, with
   the first wave's outline in `docs/build/outlines/`. A parallel plan has its
   cut and seam outlines instead. Commit only the spec's files and its outlines.
   If the project has no quick way to run one test, or no CI that runs the same
   commands, load the `emce-toolbox:foundations` skill while you write.
7. **Have it reviewed:** a Small spec only if it marks a risk, and any other
   always. Read `${CLAUDE_PLUGIN_ROOT}/steps/review.md` and follow it.
8. **Hand it over.** Link the spec and ask for approval. When it has waves, say that
   approval covers them all. List:
   - requirements the owner didn't ask for, and your own calls;
   - each shortcut the spec records as the owner's decision;
   - any fact still unverified;
   - each finding you declined or left open, with why;
   - which reviewers ran.
9. **On approval,** change the status to `Status: approved <date>`, with each
   status line the contracts tie to it, and commit. For a parallel plan, end the
   session there: the owner takes the spec to a coordinator. Otherwise load the
   `emce-toolbox:build` skill.

**After "just dive in",** do only steps 1, 3 and 6, with the small form and the line
`Status: dive in <date>`. Then load the `emce-toolbox:build` skill.

**When the owner asks for an autonomous run,** don't wait for them. Make the
choices in steps 2 and 4 yourself, and skip step 8: its list goes in the ledger
as `Ruling:` lines. Once step 7 leaves no `critical` open, do step 9 with
`Status: dive in <date>`. Larger work still gets its waves. If you can't tell whose
approval they mean, ask before you start.
