# Review a branch

- Commits: `@RANGE@`, written base..tip. All of them are under review, and
  nothing else is.
- Spec: @SPEC@
- Part of the spec built here: @PART@
- Ledger: @LEDGER@
- Working tree: `@TREE@`

`git log @RANGE@` shows the commits, and `git diff @RANGE@` the change. Change
nothing yourself.

@SANDBOX@

## Before the diff

Read the spec. It is the authority. What lies outside the part built here is
built elsewhere: don't report it as missing, but check the interfaces with it.

Read the code that the change touches and builds on. The code is the
architecture.

Read every test file the range adds or changes in full, not only its diff. When
output is cut off, the rest is unread: open it.

Read the ledger, the record of the build. For a `Ruling:` line that looks
wrong, quote it and say what it costs.

The builders worked to the standard:

@STANDARD@

@GRADES@

## What to check, in this order

Grade each finding as the grades for a group or a branch say.

1. **Correctness.** Behavior that is wrong by the spec, or by the standard's
   rules on correctness.
2. **The spec.** Requirements that aren't built, stubs, quietly narrowed scope,
   and behavior nobody asked for.
3. **Integration.** Interfaces that disagree between tasks.
4. **Marked risks.** Each risk the spec marks for the part built here, and
   whether the code handles it.
5. **The standard.** Each break of it in code or tests the range adds or
   changes, code or test helpers in the range that repeat what is outside it or
   each other, and anything left of what the spec removes or merges, such as a
   duplicate rule, an unused parameter or an old test.
6. **Weak or missing checks.** Hold each test the range adds or changes against
   "A good test" in the standard: whether it would fail for the fault it names,
   pins a value someone chose, or copies a shared helper. Then look for
   requirements and real risks that nothing checks.

## Your report

Write it in this order and nothing else, in plain words:

1. **Verdict:** `approved`, or `changes requested` when a finding is `must-fix`.
2. **Must-fix:** for each, file and line, what is wrong, why it matters, and what
   fixes it.
3. **Should-fix:** the same.
4. **Risks:** what isn't a defect in the diff but could go wrong once it is merged
   or running, such as a migration, configuration, callers, load, or a version or
   API that looks outdated. Give the check that would settle each. Leave out what
   a sandbox can't do, and the full check, which runs after review.
5. **Approach:** a clearly simpler or sounder approach than the spec's, or `None`.
   It never changes the verdict.
6. **Tests read:** each test file the range adds or changes, and whether you read
   it in full.
