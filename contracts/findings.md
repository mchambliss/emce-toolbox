## Grades

**A spec or an outline:**

- `critical`: left alone, it would build the wrong thing, or it plans a break of
  the standard that the spec doesn't record as the owner's decision. So is a
  decision that rests on a fact that is wrong, out of date, or listed without a
  source and date.
- `minor`: everything else.

**A group or a branch:**

- `must-fix`: it blocks a merge. Every break of the standard is `must-fix`, never
  `should-fix` or a risk. That includes a copy the work adds, even when its
  fix needs files outside the work. Only a copy that predates the work, in code
  it doesn't change, can be an `Idea:` line.
- `should-fix`: worth doing, and it doesn't block.

**A missing check** in a group or a branch:

- `must-fix`: a requirement or a real risk that nothing checks, when the spec
  doesn't give it to an agent run or a person. The finding names the behavior,
  what triggers it, what it costs, and why the tests miss it.
- `should-fix` at most: the spec left it to an agent run or a person, and there
  is a reasonable test for it.
- Not a finding: a generic request for more coverage.

**Not findings:**

- in any review: an unlikely case with little cost;
- in a spec or an outline: a choice the spec leaves to the builder, and a
  missing rejected alternative, since a reviewer can't see what was weighed;
- in a group or a branch: what the reviewer can't point at, a style preference,
  a borderline call on the standard, anything the spec rules out, the
  requirements of a task with a `set aside` line, and a problem a `Ruling:` line
  already names, unless it breaks the standard or the ruling itself looks wrong.
