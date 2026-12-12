---
name: diagnose
description: Use for a bug, a failing test, or behavior nobody expected, before proposing a fix.
---

# Find the cause, then fix it

1. **Reproduce it.** Read the whole error, and look at what changed recently: the
   code, its dependencies, the settings, the machine. If it fails only sometimes,
   repeat it until you know how often, or you can't tell a fix from luck.
2. **Find the cause, not the symptom.** Follow the bad value back to where it first
   goes wrong. Compare with something that works, and check every difference. If you
   can't explain the failure yet, gather more evidence.
3. **Write a failing test that shows the bug.** It must fail for the cause you
   found.
4. **Change one thing at a time.** If a fix doesn't work, undo it before you try the
   next, and go back to step 2 with what it showed you.
5. **After three failed fixes, stop and question the design.** Say which part of it
   you now doubt, and why. During a build, put that in the task's `set aside` line,
   or in your report if you're a builder.

Fix it at its size. Most fixes are fast lane. During a build, the fix is part of the
task. If the cause needs a larger change, explain it to the owner and load the
`emce-toolbox:brainstorm` skill.

Before you commit, take out whatever you added only to find the cause.
