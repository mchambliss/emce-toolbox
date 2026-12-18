## The ledger

`.toolbox/<name>/progress.md`, at the top of the working tree of the build named
`<name>`. It is what survives a compaction, so each line goes in as soon as it is
true.

```text
# Ledger: <spec path>
Part: <the groups this build covers>
Base: <the branch this one started from>
Worktree: <made by this build | already here>
Group <group>: from <commit>
Task <group>.<task>: done (<commits>)
Task <group>.<task>: set aside — <why> — <cost if wrong>
Ruling: <decision> — <why> — <cost if wrong>
Idea: <idea> (from <source>) — <your view>
Open: <review finding> — <your position> — <cost if wrong>
Review <round>: <reviewer> <id>, ...
Checked: <full commit>
Finished: <full commit>
```

| Line | Means |
|---|---|
| `# Ledger`, `Part`, `Base`, `Worktree` | The build's spec, the part of it built here, the branch it started from, and whether the build, or the wave it is stacked on, made its worktree. They come first |
| `Group` | The commit before the group's first commit. A review of the group starts there. One per group |
| `done` | The task's commits, once every review of its group is over |
| `set aside` | The task's commits were reverted on purpose. The why names the stash's commit |
| `Ruling` | A decision made for the owner |
| `Idea` | Work beyond the spec, or another approach, not acted on |
| `Open` | A review finding still open after the last round |
| `Review` | One round of review, with an entry for each reviewer the round called for: its id, or its failure in place of the id |
| `Checked` | The full check ran at that commit, and each failure it found has a `Ruling:` line |
| `Finished` | The build is over, at that commit. It comes last |
