# Review a spec

- Spec: @SPEC@
- Scope: @SCOPE@
- Working tree: `@TREE@`

Agents will build this spec as written, without asking its owner. You didn't
write it, and you change nothing. Read all of it, and the code it builds on.

When the scope is one wave's outline, check that outline against the rest of
the spec and report on nothing else.

If you run in Antigravity or Codex, your sandbox is read-only, has no network,
and can't build or run tests. Open files with your file tool only inside the
working tree, and don't follow a symlink out of it. Look at a file elsewhere only
with a command like `grep` or `sed -n`. Never ask to run anything outside the
sandbox: a refused request ends your review. When a check fails in the sandbox,
leave it and say so. You can't look facts up, so say when one only looks wrong
from memory.

Builders will work to this standard, and reviewers will judge their code by it:

@STANDARD@

## Grades

- `critical`: left alone, it would build the wrong thing, or it plans a break of
  the standard that the spec doesn't record as the owner's decision.
- `minor`: everything else.

## What to check

**The design**

- It says what is built and why, its decisions, the outside facts it rests on,
  and how it is built. For more than 5 tasks it also has goals, non-goals,
  anti-goals, constraints, the approaches considered, with the one picked and
  why, and a design that says how the relevant code is divided today and how the
  work changes it, building on the code's own units. For a new project, it lays
  out the initial architecture.
- Independent subsystems get specs of their own.
- A requirement two competent engineers could read differently: name both
  readings and what each would build.
- A place where a builder would have to guess, and a wrong guess would change the
  result: give the question the author must answer.
- Sections that contradict each other.
- Placeholders: TBD, TODO, "handle appropriately", "as needed".
- A choice about an interface, a dependency, a data format or a migration that is
  implied, not stated as a decision.

**The outside facts**

- Each fact about outside technology that a decision rests on has a source and
  the date it was checked. That covers versions, APIs, platform capabilities and
  limits.
- A decision is `critical` when it rests on a fact that is wrong, out of date, or
  listed without a source and date.
- A fact marked `unverified` needs a spike or a question for the owner.

**The build outline**

- Every requirement reaches a task, and every task traces to a requirement.
- Each group is tasks that share code (not unrelated tasks of the same kind) and
  fits one builder and one review.
- Each group builds and passes its checks on its own, without needing a later
  group.
- The shape lets the code keep the standard: each unit the work adds or
  extracts has a responsibility, an interface and one home; each data format
  that two tasks share is named; each new rule has the unit that owns it; and
  each unwieldy file a task changes has a split.
- It extracts code the work touches that is copied or tangled, where the work
  warrants it, with a unit in the shape for the whole of each copy. It adds
  nothing for a need the work doesn't have.
- Behavior that depends on time, input or outside services has a way for tests to
  control it.
- It holds no text the build doesn't need, such as a function's body, the
  steps to write one, or a repeat of the code or of another section.
- Each requirement has the cheapest check that proves it. Work left for a person
  says so.
- Each task that risks data loss, a security hole or a concurrency bug is marked,
  and no other.
- The inputs most likely to break it are listed, each with its test.
- When the project has no quick way to run one test, or no CI running the same
  commands, the first group sets that up, or the spec says why not.
- Work over about 12 tasks is cut into waves. Only the next wave needs a full
  outline.

**Not findings**

- A choice the spec leaves to the builder.
- A missing rejected alternative. You can't see what was weighed.

## Your report

Write it in this order and nothing else, in plain words:

1. **Verdict:** `approved`, or `changes requested` when a finding is `critical`.
2. **Critical:** for each, where it is, what is wrong, and what fixes it.
3. **Minor:** the same.
4. **Solid:** one line on what not to touch.
