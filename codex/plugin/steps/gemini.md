# Gemini reviews

For the rest of this session, Gemini is a third reviewer of every spec and
outline. Read `review.md`, in this file's folder. All of it holds for Gemini too,
with these commands.

Before its first review:

```bash
<plugin>/bin/review-check gemini
```

Start it with the others, from the working tree, as a background command:

```bash
<plugin>/bin/agy-review --prompt "<prompt>" --out "<folder>/gemini-1.md"
```

It prints `ok conversation=<conversation>`, and its review is in `gemini-1.md`. A
later round resumes it:

```bash
<plugin>/bin/agy-review --prompt "<folder>/review-<round>.md" --out "<folder>/gemini-<round>.md" --resume <conversation>
```

Gemini failed when either command prints a `fail` line, or its review is empty.
Quote the `fail` line.
