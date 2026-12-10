# Review a branch

- Commits: `@RANGE@`, written base..tip. All of them are under review, and
  nothing else is.
- Spec: @SPEC@
- Part of the spec built here: @PART@
- Ledger: @LEDGER@
- Working tree: `@TREE@`

`git log @RANGE@` shows the commits, and `git diff @RANGE@` the change. Change
nothing yourself.

If you run in Antigravity or Codex, your sandbox is read-only, has no network,
and can't build or run tests. Don't try: others run the tests. Open files with
your file tool only inside the working tree, and don't follow a symlink out of it.
Look at a file elsewhere only with a command like `grep` or `sed -n`. Never ask to
run anything outside the sandbox: a refused request ends your review. When a check
fails in the sandbox, leave it. Don't list what the sandbox can't do as a risk.

## Before the diff

Read the spec. It is the authority. What lies outside the part built here is
built elsewhere: don't report it as missing, but check the interfaces with it.

Read the code that the change touches and builds on. The code is the
architecture.

Read the ledger, the record of the build:

- `Task <id>: set aside` means the task's commits were reverted on purpose. Its
  requirements aren't missing.
- A `Ruling:` line is a decision made for the owner. Don't report a problem that
  a ruling already names. If a ruling looks wrong, report that: quote it and say
  what it costs.

Work the standard needs is part of the spec. Neither a ruling nor the spec
excuses a break of the standard, unless the spec records the owner's decision
to allow it.

The builders worked to the standard:

@STANDARD@

## Grades

- `must-fix` blocks a merge. Every break of the standard is `must-fix`.
- `should-fix` is worth doing and doesn't block.

## What to check, in this order

1. **Correctness.** Behavior that is wrong or fragile, and an error swallowed
   where nothing handles it. Where the spec is silent about an input, judge by
   what a reasonable user would expect.
2. **The spec.** Requirements that aren't built, stubs, quietly narrowed scope,
   and behavior nobody asked for.
3. **Integration.** Interfaces that disagree between tasks.
4. **Marked risks.** Each risk the spec marks for the part built here, and
   whether the code handles it.
5. **The standard.** Each break of it, and code in the range that repeats code
   outside it.
6. **Missing checks.**
   - `must-fix`: a requirement or a real risk that nothing checks, when the spec
     doesn't give it to an agent run or a person. Name the behavior, what
     triggers it, what it costs, and why the tests miss it.
   - `should-fix` at most: the spec left it to an agent run or a person, and you
     see a reasonable test.
   - Not a finding: a generic request for more coverage.

Report only what you can point at. These aren't findings: an unlikely case with
little cost, a style preference, a borderline call on the standard, and anything
the spec rules out. A clear break of the standard stays `must-fix`.

## Your report

Write it in this order and nothing else, in plain words:

1. **Verdict:** `approved`, or `changes requested` when a finding is `must-fix`.
2. **Must-fix:** for each, file and line, what is wrong, why it matters, and what
   fixes it.
3. **Should-fix:** the same.
4. **Risks:** what isn't a defect in the diff but could go wrong once it is merged
   or running, such as a migration, configuration, callers, load, or a version or
   API that looks outdated. Give the check that would settle each.
5. **Approach:** a clearly simpler or sounder approach than the spec's, or `None`.
   It never changes the verdict.
