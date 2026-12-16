# Closing report

The owner reads this instead of following the build. Use the short form for a
Small build, and the full form for any other.

| Section | Short | Full |
|---|---|---|
| **Needs your attention** | One list, called Decisions | By kind |
| **What was built** | The outcome | Also the branch, its tip, and every change from the spec |
| **Hand checks:** what no test or agent covered, each with its expected result | Yes | Yes |
| **Risks:** yours and the reviews', each with the check that would settle it | No. Make each one left from the review a hand check | Yes |
| **Friction:** what got in the way from outside the change, what it cost, and what would remove it | No | Four at most |
| **Reviews:** the rounds, and any reviewer that failed | One line | One line |

For stacked waves, one report covers them all. Take in each earlier wave's, which is
`report.md` beside its ledger, but for what a later wave settled.

**Needs your attention** holds:

- every `Ruling:` line, with its cost if wrong;
- every `Open:` line, with what you recommend;
- every `Idea:` line, with your view;
- deferred work: each task set aside and why, its stash's commit, and anything else
  in the spec that wasn't built;
- if another wave follows, what the `emce-toolbox:brainstorm` skill lists when it
  hands over a spec, for that wave's outline.

Go through the whole ledger for it. The ledger is deleted with the worktree, so
nothing the owner must decide may be only there.
