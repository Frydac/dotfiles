# Sourced from zshrc.zsh after `bindkey -v`.

# In vi insert mode, backspace/ctrl-w/ctrl-u default to the vi-* widgets, which
# refuse to delete past the point where insert mode was (re)entered, e.g. after
# Esc + 'a'/'i'/'A'. Use the regular widgets so they always work.
bindkey -M viins '^?' backward-delete-char
bindkey -M viins '^H' backward-delete-char
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' backward-kill-line
