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

# Knowledge base

If `/home/emile/kb/index.md` exists, it is my shared knowledge base: projects (one folder per story or larger work item) and
lasting knowledge, for work, my own software and personal matters. All agents on my machines use it.

- At the start of a task that is more than a quick question or small edit, read `index.md` (it has the rules) and look for
  related projects, topics and old notes, also finished ones. Search by meaning when the Basic Memory tools are available
  (MCP server `basic-memory`: `bm_search`, default hybrid mode, `all_projects: true`; its projects `kb-home`, `kb-work`,
  `kb-open` are the folders `/home/emile/kb/home`, `.../work`, `.../open`, and `notes` is `/home/emile/notes`); otherwise
  `basic-memory grep --semantic "question" --project NAME`, or `kb search words...` for exact words.
- Before starting something new, tell me if a similar project exists and ask whether to continue there. Otherwise create one with
  `kb new AREA SLUG "Title"`, if the work is large enough to be worth keeping.
- While working, keep the project's `README.md` current (status, decisions, what was learned), and run `kb index` afterwards.
  Use this instead of your own private memory for lasting facts.
- Documentation that belongs to the code stays in its repo.
- It is private: never copy its contents into public repos (including my dotfiles), and don't copy between its areas.
