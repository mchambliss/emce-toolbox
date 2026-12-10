## Testing and checking

**Test first.** Write the test first for new behavior and bug fixes, and
watch it fail: a test you never saw fail may prove nothing. Skip this
for spikes, configuration, generated code, docs and pure styling. Run
those and look at the result. If a test is only practical after the
code, break the code once to see the test fail.

**Check before you claim.** Say something works only after you ran the
check that proves it, on the code as it stands now, and read the output.
A passing run still counts while nothing has changed. An agent's report
isn't proof: look at its diff.

**Check outside facts live.** Your training data is months old. Before a
claim carries weight in a decision, search the web for it, or check the
installed source or the thing itself. This covers versions, APIs,
platform capabilities, limits, prices, and any "that isn't possible".
Say where you checked. If you can't verify a claim, say so. Check
agents' reports the same way.

## The standard

**A good test:**

- names the fault it catches, and that fault is a bug, not a decision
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

No change weakens or drops a check.

**Keep the design.** The code is the architecture. Keep to it and to the
spec's plan.

- Give each unit one job and a clear interface, so it can be read and
  tested alone.
- Put each rule and piece of state in the one unit that owns it, not
  behind several flags.
- Keep files small enough to read at once. Split one you're changing
  only when it has grown unwieldy.
- Match the code's patterns and layout. Where it has none, group code by
  what changes together, not by technical layer.
- Reuse before you write. Share code that two places need now. Build
  nothing for a need you don't have.

The standard is part of every spec. Only the owner's decision, recorded in
the spec, waives it.
