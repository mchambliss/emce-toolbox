# Review findings

Read `../contracts/findings.md`, from this file's folder. It gives the grades,
and what isn't a finding.

Check each finding against the spec or the code. Grade it yourself, whatever its
reviewer called it. Decline a wrong one, or one that isn't a finding, with a
reason. Count one that two reviewers raised once.

| | Spec or outline | Group or branch |
|---|---|---|
| Fix | Every `critical`, and each `minor` worth taking | Every `must-fix`, and each `should-fix` that someone using the software would meet |
| Not fixed | The handover lists it, with why | A `Ruling:` line |
| Asks for more than the spec, or another approach | The handover lists it, with your view | An `Idea:` line |
| Another round | Only after a real `critical`. Two rounds at most | Only after you fix a `must-fix`, or make a fix that adds a unit or new logic. Three rounds at most |
| Who reviews again | Both | Whoever raised a finding that called for it |
| Still open after the last round | The handover lists it, with your position | An `Open:` line |

- Fix everything in one pass, from the complete list:
  - On a spec, or outside a build: do it yourself.
  - On a branch in a build: give the list to one builder, with `model: sonnet`
    and `effort: medium` only when every fix is routine, and otherwise neither.
- Then run the tests for the fixes, and commit each fix by itself. Outside a
  build, run the project's full check.
- Check each risk a group or branch review names. One that proves real is a
  finding. Drop one that the build's own checks settle. The rest go in the
  closing report.
