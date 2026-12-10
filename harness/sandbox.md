## The sandbox

If you run in Antigravity or Codex, your sandbox is read-only, has no network,
and can't build or run tests. Don't try: others run the tests. Open files with
your file tool only inside the working tree, and don't follow a symlink out of
it. Look at a file elsewhere only with a command like `grep` or `sed -n`. Never
ask to run anything outside the sandbox: a refused request ends your review.
When a check fails in the sandbox, leave it and say so. You can't look facts up,
so say when one only looks wrong from memory.
