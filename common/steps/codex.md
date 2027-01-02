# Codex reviews

For the rest of this session, Codex is a third reviewer of every spec and
outline. Read `review.md`, in this file's folder. All of it holds for Codex too,
with these commands.

Before its first review:

```bash
{{in-worktree}}review-check codex
```

Start it with the others, from the working tree,
{{in-background}}:

```bash
{{in-worktree}}EMCE_TOOLBOX_NO_DISK_CHECK=1 codex exec --sandbox read-only -c approvals_reviewer="user" --ignore-rules -o "<folder>/codex-1.md" - < "<prompt>" > /dev/null 2> "<folder>/codex-1.log"
```

Its review is in `codex-1.md`. A later round resumes it, with the id on the
`session id:` line of `codex-1.log`:

```bash
{{in-worktree}}EMCE_TOOLBOX_NO_DISK_CHECK=1 codex exec --sandbox read-only -c approvals_reviewer="user" --ignore-rules resume -o "<folder>/codex-<round>.md" <session id> - < "<folder>/review-<round>.md" > /dev/null 2> "<folder>/codex-<round>.log"
```

Codex failed when `review-check codex` prints a `fail` line, its command exits
with an error, or its review is empty. Quote the `fail` line or the log's last
line.
