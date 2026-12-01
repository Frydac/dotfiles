---
name: review-notes
description: Annotate your own code changes hunk-by-hunk in .review/notes.txt so the user can review them in Neovim, and act on the user's line comments in .review/feedback.txt. Use when the user asks to "write review notes", "annotate the changes", "explain the hunks", "review mode", or to "address/handle the review feedback" / "check feedback.txt".
---

# Review notes

The user reviews your changes in Neovim, not in your chat output. Neovim
shows `.review/notes.txt` as virtual lines next to the code and walks the
entries in order with the quickfix list. The user leaves line comments in
`.review/feedback.txt`. Both files use the format below.

## Where the files live

`.review/` sits in the git toplevel of your working directory, or in the
working directory itself if it isn't a git repo. Create it if it's missing.
It is gitignored globally, so never `git add` it.

## File format

```
# One-line summary of the whole change (optional header, only before the first entry)
/abs/path/to/file.c:42: First line of the note, which the quickfix list shows
    Continuation lines are indented (any whitespace) and belong to the
    entry above. Blank lines are ignored.
/abs/path/to/file.c:80-95: A note can cover a line range (start-end).
```

- One entry per line: `PATH:LINE: text` or `PATH:START-END: text`.
- Use **absolute** paths and line numbers in the file **as it is now** (after
  your edit). Point at the first changed line of the hunk, and give the
  range when the hunk is longer than a few lines.
- Entries outside the header must not start with `#`.

## Writing notes (after you make changes)

1. List your hunks with `git diff -U0` and `git diff --cached -U0`, and use
   `git status --porcelain` for new files. Annotate only the hunks *you*
   made in this task. If the user already had uncommitted changes, leave
   theirs alone.
2. **Overwrite** `.review/notes.txt` with one entry per meaningful hunk, in
   the order a reviewer should read them: entry point or core change first,
   then callers, then tests and mechanical fallout.
3. Every note says **why**, not just what. Explain the normal flow first;
   include alternatives, invariants, risks, or uncertainty only where they
   help the reviewer understand or assess that hunk. Do not turn each note
   into a checklist of design concerns. Group trivial mechanical hunks
   (renames, imports, formatting) into one entry, or skip them.
4. Keep the first line of each entry to about 100 characters. Put details
   on continuation lines, and keep each note under about 8 lines.
5. In chat, just say that the notes are written and give the path. Don't
   repeat their content.

## Clarity and context

- Assume the reviewer has not followed the implementation process or read
  earlier chat. Start with the purpose of the change and a short explanation
  of what calls what, anchored to the entry point or core change. Then walk
  through the details in that order; do not repeat the overview in every note.
- Use plain language and concrete examples. Define terms such as "owner",
  "projection", or "retirement", or replace them with specific components
  and actions. Names that are familiar to the author may not explain intent
  to someone encountering the code for the first time.
- Clearly distinguish what works at the current checkpoint, temporary
  limitations, and the intended final behavior. Do not describe an
  intermediate implementation stage as though it were a permanent design
  restriction or assume the reviewer remembers the implementation plan.
- Keep each note focused on one idea. Explain the ordinary behavior before
  exceptional cases. Prefer a short input -> action -> result example over
  a dense list of abstractions, safeguards, and deferred decisions.
- Keep deferred cleanup separate from the explanation needed to review the
  current change. Include it only when relevant, and label it as deferred.
- Before finishing, read the notes as a newcomer: can the reviewer tell what
  the code is for, how control/data flows, and why this hunk is needed without
  reconstructing context from the conversation?

## Handling feedback

When the user asks you to address the review/feedback:

1. Read `.review/feedback.txt`. Each entry is one comment from the user,
   anchored at that file and line range. It can also be a reply to your note
   at that location, so reread that note in `.review/notes.txt`.
2. Act on each comment: change the code, or answer if it's a question.
   Don't change code just to answer a question.
3. Rewrite `.review/notes.txt` for the new state of the code (line numbers
   may have moved). For every feedback entry, include an entry at the
   relevant (current) location whose first line starts with `[re]`, saying
   what you did or answering the question. Keep the notes from earlier hunks
   that are still relevant, with corrected line numbers.
4. Empty `.review/feedback.txt` (truncate it, don't delete it) once
   everything is handled. If you skip a comment on purpose, leave it in the
   file and say why in a `[re]` note.
