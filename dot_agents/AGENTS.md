<!--
Shared global instructions for all AI coding agents.
Master copy: ~/.agents/AGENTS.md (managed by chezmoi). Linked from:
  ~/.claude/CLAUDE.md (via @import), ~/.codex/AGENTS.md, ~/.rovodev/AGENTS.md,
  ~/.gemini/GEMINI.md, ~/.pi/agent/AGENTS.md
Edit this file (or its chezmoi source), not the links.
-->

# Path output formatting

When referencing a source location, format it as `path:line` (or
`path:line:column` when you know the column) so it's clickable via my kitty
`regex` hints (ctrl+shift+m, see ~/notes/kitty.md):

- Use an absolute path (`/home/emile/...`) or a path relative to the cwd.
- Make sure there is white space before and after the path.
- Never use `~`-prefixed paths — kitty/nvr won't expand them.
- Put line (and optional column) after single colons: `src/foo.c:42` or
  `src/foo.c:42:7`. No space around the colons.
- Don't write it as prose like `foo.c (line 42)` — that won't match the hint.

# Dotfiles (chezmoi)

My dotfiles are managed with chezmoi (source: `/home/emile/.local/share/chezmoi`,
a git repo). Whenever you create or change a config/dotfile in my home dir
(e.g. `~/.emile_sh/`, `~/.config/`, agent configs like `~/.claude/`, `~/.codex/`,
`~/.rovodev/`):

- Check whether it's managed: `chezmoi managed | grep <path>` (or
  `chezmoi source-path <file>`).
- If it's managed, sync your change into the source with `chezmoi add <file>`
  (first check `chezmoi diff <file>` so you don't clobber unrelated drift).
  For `modify_`/template sources, edit the source instead of `chezmoi add`.
- If it's a new file in a directory that's already tracked, or it clearly belongs
  with my dotfiles, add it with `chezmoi add` and say so. If unsure, ask.
- Never pull in secrets (auth tokens, credentials, history, caches, session data).
- Don't commit or push the chezmoi repo unless I ask.
