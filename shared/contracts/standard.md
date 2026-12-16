## The standard

**Correctness.** Where the spec is silent about an input, do what a reasonable
user would expect. Never swallow an error that nothing handles.

**A good test:**

- names the fault it catches, and that is a bug, not a decision
  someone might change on purpose;
- checks what the code does, not how it is written;
- has an expected value worked out by hand, never by the code under test;
- uses the real thing, and fakes only what is slow or outside the project;
- never checks the fake itself;
- controls time with an injected clock, or waits for a condition, never
  a fixed sleep;
- needs no test-only hook in production code;
- uses the shared test helpers, not a copy;
- is the cheapest one that proves the requirement.

Every requirement and real risk has a check: a test, unless the spec gives it
to an agent run or a person. No change weakens or drops a check.

**Keep the design.** The code is the architecture. Keep to it and to the
spec's plan.

- Give each unit one job and a clear interface, so it can be read and
  tested alone.
- Put each rule and piece of state in the one unit that owns it, not
  behind several flags.
- Keep files small enough to read at once. Split one you're changing
  only when it's unwieldy.
- Match the code's patterns and layout. Where it has none, group code by
  what changes together, not by technical layer.
- Reuse before you write. Share code that two places need now. Build
  nothing for a need you don't have.
- Remove what your change leaves unused.

**Comments** explain the code, never its build: no task, wave, stream,
review or finding. Keep a true one when you edit, move or trim its code.

The standard is part of every spec. Only the owner's decision, recorded in
the spec, waives it.
