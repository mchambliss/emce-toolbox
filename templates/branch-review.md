# Review code

- Scope: @SCOPE@
- Spec: @SPEC@
- Part of the spec built here: @PART@
- Ledger: @LEDGER@
- Working tree: `@TREE@`

@VIEW@ Change nothing yourself.

@SANDBOX@

## Before you check

When a spec is named above, read it. It is the authority. What lies outside the
part built here is built elsewhere: don't report it as missing, but check the
interfaces with it.

Read the code that the work under review touches and builds on. The code is the
architecture.

The tests under review are the tests, test setup, fakes and test helpers that the
work under review adds or changes, or in a review of the whole project the tests
of the code you report on. Read each one whole, with the setup, fakes and helpers
it runs with. Except in a review of the whole project, skip the other tests in the
same file. When output is cut off, the rest is unread: open it.

When a ledger is named above, read it: it is the record of the build. For a
`Ruling:` line that looks wrong, quote it and say what it costs.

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
5. **The standard.** Each break of it in the tests under review or in other code
   the work under review adds or changes, code or test helpers in the work that
   repeat what is outside it or each other, and anything left of what the spec
   removes or merges. Search the working tree for copies and leftovers: either can
   sit outside what the work changes. For a copy, name the files its fix needs,
   even outside the work.
6. **Weak or missing checks.** Hold each test under review against "A good test"
   in the standard: whether it would fail for the fault it names, pins a value
   someone chose, or copies a shared helper. Then look for requirements and real
   risks that nothing checks.

## Your report

Write it in this order and nothing else, in plain words:

1. **Verdict:** `approved`, or `changes requested` when a finding is `must-fix`.
2. **Must-fix:** for each, file and line, what is wrong, why it matters, and what
   fixes it.
3. **Should-fix:** the same.
4. **Risks:** what isn't a defect in the diff but could go wrong once it is merged
   or running, such as a migration, configuration, callers, load, or a version or
   API that looks outdated. Give the check that would settle each. Leave out what
   a sandbox can't do, and the full check, which runs at the end.
5. **Approach:** a clearly simpler or sounder approach than the spec's, or `None`.
   It never changes the verdict.
6. **Tests read:** the tests under review, grouped by file, and whether you read
   each test, not each file, whole, with its setup and helpers.
