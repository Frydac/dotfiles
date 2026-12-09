# ai-sessions: fuzzy-find AI agent CLI sessions (claude, codex, rovodev, gemini)
# across all directories, then cd into the session's dir and resume it.
#
#   ai-sessions [query]    (alias: ais)
#
# fzf keys:  enter = cd + resume   ctrl-o = only cd   ctrl-y = copy session id
# Needs: fzf, jq, sqlite3 (codex)

zmodload -F zsh/datetime b:strftime
zmodload -F zsh/stat b:zstat

# Prints one line per session, newest first:
#   epoch \t date \t agent \t dir \t title \t id
_ai_sessions_list() {
  emulate -L zsh
  setopt null_glob
  local f id dir title mtime d

  {
    # --- claude: ~/.claude/projects/<encoded-dir>/<id>.jsonl
    for f in ~/.claude/projects/*/*.jsonl; do
      id=${f:t:r}
      dir=$(grep -m1 -o '"cwd":"[^"]*"' $f); dir=${${dir#\"cwd\":\"}%\"}
      title=$(grep -o '"customTitle":"[^"]*"' $f | tail -1); title=${${title#*:\"}%\"}
      if [[ -z $title ]]; then
        title=$(grep -o '"aiTitle":"[^"]*"' $f | tail -1); title=${${title#*:\"}%\"}
      fi
      if [[ -z $title ]]; then
        # first plain-text user prompt
        title=$(grep -m1 '"type":"user","message":{"role":"user","content":"' $f \
          | jq -r '.message.content' 2>/dev/null | head -1)
      fi
      zstat -A mtime +mtime $f
      print -r -- "$mtime"$'\t'claude$'\t'"$dir"$'\t'"$title"$'\t'"$id"
    done

    # --- codex: thread index in sqlite (much faster than reading rollouts)
    local db=(~/.codex/state_*.sqlite(N))
    if (( $#db )) && (( $+commands[sqlite3] )); then
      sqlite3 -separator $'\t' ${db[-1]} "
        select updated_at, 'codex', cwd,
               replace(replace(coalesce(nullif(name,''), nullif(title,''), first_user_message), char(10), ' '), char(9), ' '),
               id
        from threads
        where archived = 0 and agent_role is null" 2>/dev/null
    fi

    # --- rovodev: ~/.rovodev/sessions/<id>/metadata.json
    for f in ~/.rovodev/sessions/*/metadata.json; do
      id=${f:h:t}
      zstat -A mtime +mtime ${f:h}/session_context.json 2>/dev/null || zstat -A mtime +mtime $f
      jq -r --arg t $mtime --arg id $id \
        '[$t, "rovodev", .workspace_path, (.title // "" | gsub("[\t\n]"; " ")), $id] | @tsv' $f 2>/dev/null
    done

    # --- gemini: ~/.gemini/tmp/<project>/chats/session-*.json[l]
    for f in ~/.gemini/tmp/*/chats/session-*.json(|l); do
      id=$(grep -m1 -o '"sessionId": *"[^"]*"' $f); id=${id%\"}; id=${id##*\"}
      dir=$(<${f:h:h}/.project_root) 2>/dev/null
      zstat -A mtime +mtime $f
      print -r -- "$mtime"$'\t'gemini$'\t'"$dir"$'\t'"${f:t:r}"$'\t'"$id"
    done
  } | sort -t $'\t' -k1,1nr | while IFS=$'\t' read -r mtime a dir title id; do
    strftime -s d '%Y-%m-%d %H:%M' $mtime
    print -r -- "$mtime"$'\t'"$d"$'\t'"$a"$'\t'"${dir/#$HOME/~}"$'\t'"${title[1,100]}"$'\t'"$id"
  done
}

ai-sessions() {
  emulate -L zsh
  local out key line agent dir id
  out=$(_ai_sessions_list | fzf \
      --delimiter $'\t' --with-nth 2,3,4,5 --tabstop 2 \
      --query "$*" --no-sort --expect ctrl-o \
      --header 'enter: resume   ctrl-o: cd only   ctrl-y: copy id' \
      --bind 'ctrl-y:execute-silent(printf %s {6} | wl-copy 2>/dev/null || printf %s {6} | xclip -sel clip)+abort' \
      --preview 'printf "agent: %s\ndir:   %s\nid:    %s\ndate:  %s\n\n%s\n" {3} {4} {6} {2} {5}' \
      --preview-window 'down,7,wrap') || return

  key=${out%%$'\n'*}
  line=${out#*$'\n'}
  [[ -z $line ]] && return
  agent=${${(ps:\t:)line}[3]}
  dir=${${(ps:\t:)line}[4]}
  id=${${(ps:\t:)line}[6]}
  dir=${dir/#\~/$HOME}

  if [[ ! -d $dir ]]; then
    print -u2 "ai-sessions: directory no longer exists: $dir"
    return 1
  fi
  cd -- $dir || return
  [[ $key == ctrl-o ]] && return

  local -a cmd
  case $agent in
    claude)  cmd=(claude --resume $id) ;;
    codex)   cmd=(codex resume $id) ;;
    rovodev) cmd=(acli rovodev run --restore $id) ;;
    gemini)  cmd=(gemini --resume $id) ;;
  esac
  print -s -- "${(q)cmd[@]}"   # add to zsh history so it's easy to re-run
  print -P "%F{8}\$ ${(q)cmd[@]}%f"
  "${cmd[@]}"
}

alias ais=ai-sessions
