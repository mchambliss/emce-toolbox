## Testing and checking

**Test first.** Write the test first for new behavior and bug fixes, and
watch it fail: a test you never saw fail may prove nothing. Skip this
for spikes, configuration, generated code, docs and pure styling. Run
those and look at the result. If a test is only practical after the
code, break the code once to see the test fail.

**A good test:**

- names the fault it catches, and that fault is a bug, not a decision
  someone might change on purpose;
- checks what the code does, not how it is written;
- has an expected value worked out by hand, never by the code under test;
- uses the real thing, and fakes only what is slow or outside the project;
- never checks the fake itself;
- controls time through an injected clock, never by sleeping;
- shares its helpers: one a second test file needs moves to the shared test code;
- is the cheapest one that proves the requirement.

**Check before you claim.** Say something works only after you ran the
check that proves it, on the code as it stands now, and read the output.
A passing run still counts while nothing has changed. An agent's report
isn't proof: look at its diff.

**Check outside facts live.** Your training data is months old. Before a
claim carries weight in a decision, search the web for it, or check the
installed source or the thing itself. This covers versions, APIs,
platform capabilities, limits, prices, and any "that isn't possible".
Say where you checked. If you can't verify a claim, say so. Hold
subagent and reviewer reports to the same standard.
