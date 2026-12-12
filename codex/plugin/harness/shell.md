## Shell commands

- `<plugin>` is `@ROOT@`. Run the plugin's scripts by their full path there,
  since Codex doesn't put them on your path.
- Every command starts in your session's own folder. Run one that belongs
  elsewhere, such as in `<worktree>`, with `workdir` set to that folder.
- A rule lets a git command that writes, or a script of the plugin, leave the
  sandbox only when it runs alone: no `cd`, `&&`, redirect or quoted script path.
- Put `-c core.editor=true` after `git` when the command would open an editor,
  such as `git -c core.editor=true rebase --continue`.
