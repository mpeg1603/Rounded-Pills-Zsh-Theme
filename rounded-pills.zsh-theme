# vim:ft=zsh ts=2 sw=2 sts=2
#
# rounded-pills - two-line, rounded powerline prompt
# (rewrite of the agnosterzak/agnoster themes)
#
#   ╭─  1  ~/projects/app   main ↑1 ●2 1  ─────────────   4s  09.12.26 00:30 
#   ╰─ @null 
#
# * line 1 stretches to the window width; on narrow windows the right side is
#   dropped first, then git info is compacted, then the path is truncated
# * re-flows live when the window is resized
# * a real Linux console (TERM=linux, e.g. Ctrl+Alt+F2) has no powerline glyphs
#   and color0 equals the screen background, so a CP437 block-character glyph
#   set and visible pill backgrounds are used there, plus the console palette
#   is loaded with the theme colors
# * colors are ANSI indices, so the prompt follows the active kitty theme
#
# Options (set in ~/.zshrc before oh-my-zsh is sourced):
#   AKR_BLANK_LINE=1     empty line before every prompt (default 0)
#   AKR_TTY_PALETTE=0    don't recolor the Linux console (default 1)
#   AKR_CMD_MIN_SECS=N   show duration of commands slower than N s (default 3)

autoload -Uz add-zsh-hook
zmodload zsh/datetime zsh/parameter 2>/dev/null
setopt prompt_subst prompt_percent

: ${AKR_BLANK_LINE:=0}
: ${AKR_TTY_PALETTE:=1}
: ${AKR_CMD_MIN_SECS:=3}
export VIRTUAL_ENV_DISABLE_PROMPT=1
: ${NEWT_COLORS:="root=white,default;roottext=brightmagenta,default;helpline=lightgray,default;window=white,black;border=magenta,black;shadow=default,default;title=brightmagenta,black;label=lightgray,black;textbox=lightgray,black;acttextbox=black,magenta;entry=black,blue;disentry=gray,black;checkbox=lightgray,black;actcheckbox=black,magenta;listbox=lightgray,black;actlistbox=black,magenta;sellistbox=brightmagenta,black;actsellistbox=black,magenta;button=black,blue;actbutton=black,magenta;compactbutton=lightgray,black;emptyscale=,gray;fullscale=,magenta"}
export NEWT_COLORS

### Glyphs --------------------------------------------------------------------
# Monochrome Nerd Font PUA glyphs in GUI (never trigger colored emoji fallback);
# pure CP437/ASCII fallback on the raw Linux console (TERM=linux, Ctrl+Alt+F2).
typeset -gA AKR_G
if [[ $TERM == linux ]]; then
  AKR_G=(
    top '┌─' bot '└─' fill '─' trunc '..'
    lcap '▐' rcap '▌' sep '▌' rsep '▐'
    err 'x' root '#' jobs '&' dur '~' venv 'py:' bat 'bat:'
    branch '' detached '@' clean '=' staged '+' modified '*' deleted '-'
    untracked '?' stash '$' conflict '!' ahead '↑' behind '↓' tag 'tag:'
  )
  _akr_tty=1
  _akr_bold='' _akr_nobold=''      # bold == "bright" on the console, keep it off
  _akr_dim=$'%{\e[90m%}'           # terminfo 'linux' has 8 colors; zsh would drop %F{8}
else
  AKR_G=(
    top '╭─' bot '╰─' fill '─' trunc '…'
    lcap $'\ue0b6' rcap $'\ue0b4' sep $'\ue0b4' rsep $'\ue0b6'
    err $'\uf00d' root $'\uf0e7' jobs $'\uf013' dur $'\uf252 ' venv $'\ue73c ' bat $'\uf240 '
    branch $'\ue0a0 ' detached $'\uf417 ' clean $'\uf00c' staged $'\uf067' modified '●' deleted $'\uf068'
    untracked '?' stash $'\uf024' conflict $'\uf071 ' ahead '↑' behind '↓' tag $'\uf02b '
  )
  _akr_tty=0
  _akr_bold='%B' _akr_nobold='%b'
  _akr_dim='%F{8}'
fi

### Linux console palette (Orchid Dusk) ---------------------------------------
# Only emit raw Linux VT palette escapes on an actual virtual console (/dev/ttyN)
if (( _akr_tty )) && [[ $AKR_TTY_PALETTE == 1 && ${TTY:-$(tty 2>/dev/null)} == /dev/tty[0-9]* ]]; then
  () {
    local -a pal=(0e0c12 de6293 a887d9 cc7ec4 b982de e086bc c49fdb e0d6e6
                  80788e ec8cb0 c5ade8 e0a6da d3acf0 f0add5 dcc2ed f3edf7)
    local i
    for i in {1..16}; do printf '\e]P%x%s' $((i - 1)) $pal[i]; done
  }
fi

### Helpers -------------------------------------------------------------------
# display width of a prompt string (escapes stripped)
_akr_w() {
  local z='%([BSUbfksu]|([FK]|){*})'
  REPLY=${(m)#${(S%%)1//$~z/}}
}

# left side: connected segments  _akr_lseg <bg> <fg> <text>
_akr_lseg() {
  if [[ -z $_akr_cur ]]; then
    _akr_buf+="%k%F{$1}${AKR_G[lcap]}"
  else
    _akr_buf+="%K{$1}%F{$_akr_cur}${AKR_G[sep]}"
  fi
  _akr_buf+="%K{$1}%F{$2} $3%F{$2} "
  _akr_cur=$1
}
# right side: connected segments  _akr_rseg <bg> <fg> <text>
_akr_rseg() {
  if [[ -z $_akr_cur ]]; then
    _akr_buf+="%k%F{$1}${AKR_G[lcap]}"
  else
    _akr_buf+="%K{$_akr_cur}%F{$1}${AKR_G[rsep]}"
  fi
  _akr_buf+="%K{$1}%F{$2} $3%F{$2} "
  _akr_cur=$1
}
_akr_end() {
  [[ -n $_akr_cur ]] && _akr_buf+="%k%F{$_akr_cur}${AKR_G[rcap]}"
  _akr_buf+='%f%k'
  _akr_cur=''
}

### Data collection (once per prompt) -----------------------------------------
_akr_git() {
  _akr_git_full='' _akr_git_short='' _akr_git_bg=''
  (( $+commands[git] )) || return

  local -a rp
  rp=(${(f)"$(command git rev-parse --git-dir --git-common-dir --is-inside-work-tree 2>/dev/null)"})
  [[ ${rp[3]} == true ]] || return
  local gitdir=$rp[1] common=$rp[2]

  local line head oid ahead=0 behind=0 staged=0 modified=0 deleted=0 untracked=0 conflicts=0
  local -a ab
  for line in ${(f)"$(command git status --porcelain=v2 --branch 2>/dev/null)"}; do
    case $line in
      ('# branch.oid '*)  oid=${line#\# branch.oid } ;;
      ('# branch.head '*) head=${line#\# branch.head } ;;
      ('# branch.ab '*)   ab=(${=${line#\# branch.ab }}); ahead=${ab[1]#+}; behind=${ab[2]#-} ;;
      ([12]' '*)
        [[ ${line[3]} != . ]] && (( staged++ ))
        case ${line[4]} in
          ([MT]) (( modified++ )) ;;
          (D)    (( deleted++ )) ;;
        esac ;;
      ('u '*) (( conflicts++ )) ;;
      ('? '*) (( untracked++ )) ;;
    esac
  done

  local ref
  if [[ $head == '(detached)' || -z $head ]]; then
    ref="${AKR_G[detached]}${oid[1,7]}"
  else
    ref="${AKR_G[branch]}${head}"
  fi

  local stash=0
  local -a stl
  [[ -r $common/logs/refs/stash ]] && { stl=(${(f)"$(<$common/logs/refs/stash)"}); stash=$#stl }

  local tag
  tag=$(command git describe --tags --exact-match HEAD 2>/dev/null)

  local mode=''
  if   [[ -d $gitdir/rebase-merge || -d $gitdir/rebase-apply ]]; then mode='REBASE'
  elif [[ -f $gitdir/MERGE_HEAD ]];       then mode='MERGE'
  elif [[ -f $gitdir/CHERRY_PICK_HEAD ]]; then mode='PICK'
  elif [[ -f $gitdir/BISECT_LOG ]];       then mode='BISECT'
  fi

  local dirty=$(( staged + modified + deleted + untracked ))
  if (( conflicts )) || [[ -n $mode ]]; then _akr_git_bg=1
  elif (( dirty ));                      then _akr_git_bg=3
  else                                        _akr_git_bg=2
  fi

  local st=''
  (( ahead ))     && st+=" ${AKR_G[ahead]}$ahead"
  (( behind ))    && st+=" ${AKR_G[behind]}$behind"
  (( conflicts )) && st+=" ${AKR_G[conflict]}$conflicts"
  (( staged ))    && st+=" ${AKR_G[staged]}$staged"
  (( modified ))  && st+=" ${AKR_G[modified]}$modified"
  (( deleted ))   && st+=" ${AKR_G[deleted]}$deleted"
  (( untracked )) && st+=" ${AKR_G[untracked]}$untracked"
  (( stash ))     && st+=" ${AKR_G[stash]}$stash"
  (( dirty + conflicts + ahead + behind )) || st+=" ${AKR_G[clean]}"
  [[ -n $tag ]]   && st+=" ${AKR_G[tag]}$tag"
  [[ -n $mode ]]  && st+=" $mode"

  # escape % so branch/tag names can't inject prompt sequences
  ref=${ref//\%/%%} st=${st//\%/%%}
  local t=${AKR_G[trunc]}
  (( ${#ref} > 34 )) && ref="${ref[1,33]}$t"
  _akr_git_full="$ref$st"

  local short=$ref
  (( ${#short} > 16 )) && short="${short[1,15]}$t"
  (( dirty ))         && short+=" ${AKR_G[modified]}"
  (( ahead ))         && short+=" ${AKR_G[ahead]}"
  (( behind ))        && short+=" ${AKR_G[behind]}"
  [[ -n $mode ]]      && short+=" !"
  _akr_git_short=$short
}

_akr_battery() {
  _akr_bat='' _akr_bat_bg=''
  local b
  for b in /sys/class/power_supply/BAT*(N); do
    [[ $(<$b/status) == Discharging ]] || return
    local pct=$(<$b/capacity)
    if   (( pct > 40 )); then _akr_bat_bg=2
    elif (( pct > 20 )); then _akr_bat_bg=3
    else                      _akr_bat_bg=1
    fi
    _akr_bat="${AKR_G[bat]}$pct%%"
    return
  done
}

_akr_preexec() { _akr_t0=$EPOCHREALTIME }

_akr_precmd() {
  _akr_ret=$?
  _akr_dur=''
  if [[ -n $_akr_t0 ]]; then
    local -i s=$(( EPOCHREALTIME - _akr_t0 ))
    if (( s >= AKR_CMD_MIN_SECS )); then
      if   (( s >= 3600 )); then _akr_dur="$((s/3600))h$((s%3600/60))m"
      elif (( s >= 60 ));   then _akr_dur="$((s/60))m$((s%60))s"
      else                       _akr_dur="${s}s"
      fi
    fi
  fi
  unset _akr_t0
  _akr_jobs=${#jobstates}
  _akr_git
  _akr_battery
  _akr_render
}

### Layout --------------------------------------------------------------------
_akr_render() {
  local REPLY _akr_buf='' _akr_cur=''
  local avail=$(( ${COLUMNS:-80} - 1 ))

  # status segment text (on Linux VT color0 == screen bg, so use a visible pill)
  local status_t='' status_bg=0 status_fg=7
  if (( _akr_tty )); then
    (( _akr_ret ))  && status_t+="${AKR_G[err]} $_akr_ret "
    (( UID == 0 ))  && status_t+="${AKR_G[root]} "
    (( _akr_jobs )) && status_t+="${AKR_G[jobs]} $_akr_jobs "
    status_bg=$(( _akr_ret ? 1 : 6 )) status_fg=0
  else
    (( _akr_ret ))  && status_t+="%F{1}${AKR_G[err]} $_akr_ret "
    (( UID == 0 ))  && status_t+="%F{3}${AKR_G[root]} "
    (( _akr_jobs )) && status_t+="%F{6}${AKR_G[jobs]} $_akr_jobs "
  fi
  status_t=${status_t% }

  # right side candidates, most important first
  local -a rbg rfg rtx
  if [[ -n $_akr_dur ]]; then
    if (( _akr_tty )); then rbg+=3; rfg+=0; else rbg+=0; rfg+=3; fi
    rtx+="${AKR_G[dur]}$_akr_dur"
  fi
  [[ -n $VIRTUAL_ENV ]]  && { rbg+=6;           rfg+=0; rtx+="${AKR_G[venv]}${${VIRTUAL_ENV:t}//\%/%%}" }
  [[ -n $_akr_bat ]]     && { rbg+=$_akr_bat_bg; rfg+=0; rtx+="$_akr_bat" }
  rbg+=5; rfg+=0; rtx+="${_akr_bold}%D{%d.%m.%y %H:%M}${_akr_nobold}"

  # widths: each segment = text + 2 padding + 1 cap/separator, plus 1 end cap
  local gitw=0 statw=0 dirw rw=0 i
  _akr_w "${(%):-%~}"; dirw=$REPLY
  [[ -n $status_t ]]     && { _akr_w "$status_t"; statw=$(( REPLY + 3 )) }
  local git_t=$_akr_git_full
  [[ -n $git_t ]]        && { _akr_w "$git_t"; gitw=$(( REPLY + 3 )) }
  local leftw=$(( 2 + statw + dirw + 3 + gitw + 1 ))

  local -a rw_each
  for i in {1..$#rtx}; do _akr_w "$rtx[i]"; rw_each+=$(( REPLY + 3 )); done
  _akr_sum_r() { rw=0; local x; for x in $rw_each; do (( rw += x )); done; (( $#rw_each )) && (( rw += 1 )) }
  _akr_sum_r

  # drop right segments (least important last) until " ─ " fits between sides
  while (( $#rtx && leftw + 3 + rw > avail )); do
    rbg[-1]=() rfg[-1]=() rtx[-1]=() rw_each[-1]=()
    _akr_sum_r
  done
  # compact git, then truncate path
  if (( leftw > avail )) && [[ -n $git_t ]]; then
    git_t=$_akr_git_short; _akr_w "$git_t"
    (( leftw -= gitw )); gitw=$(( REPLY + 3 )); (( leftw += gitw ))
  fi
  local dir_t='%~'
  if (( leftw > avail )); then
    local maxd=$(( dirw - (leftw - avail) ))
    (( maxd < 8 )) && maxd=8
    dir_t="%${maxd}<${AKR_G[trunc]}<%~%<<"
    (( leftw = leftw - dirw + maxd ))
  fi

  # line 1
  _akr_buf="${_akr_dim}${AKR_G[top]}"
  [[ -n $status_t ]] && _akr_lseg $status_bg $status_fg "$status_t"
  _akr_lseg 4 0 "${_akr_bold}${dir_t}${_akr_nobold}"
  [[ -n $git_t ]]    && _akr_lseg $_akr_git_bg 0 "$git_t"
  _akr_end
  local fillw fc=${AKR_G[fill]}
  if (( $#rtx )); then
    fillw=$(( avail - leftw - rw - 2 ))
    _akr_buf+=" ${_akr_dim}${(pl:$fillw::$fc:)}%f "
    for i in {1..$#rtx}; do _akr_rseg $rbg[i] $rfg[i] "$rtx[i]"; done
    _akr_end
  else
    fillw=$(( avail - leftw - 1 ))
    (( fillw > 0 )) && _akr_buf+=" ${_akr_dim}${(pl:$fillw::$fc:)}%f"
  fi
  _akr_l1=$_akr_buf

  # line 2
  _akr_buf="${_akr_dim}${AKR_G[bot]}"
  if (( UID == 0 )); then
    _akr_lseg 1 0 "${_akr_bold}%n${_akr_nobold}"
  elif [[ -n $SSH_CONNECTION ]]; then
    _akr_lseg 5 0 "${_akr_bold}%n@%m${_akr_nobold}"
  elif (( _akr_tty )); then
    _akr_lseg 5 0 "@%n"
  else
    _akr_lseg 0 5 "${_akr_bold}@%n${_akr_nobold}"
  fi
  _akr_end
  _akr_l2=$_akr_buf

  (( AKR_BLANK_LINE )) && _akr_l1=$'\n'$_akr_l1
}

# re-flow line 1 when the window is resized
TRAPWINCH() {
  [[ -n $_akr_l1 ]] || return
  _akr_render
  zle && zle reset-prompt 2>/dev/null
}

precmd_functions=(_akr_precmd ${precmd_functions:#_akr_precmd})
add-zsh-hook preexec _akr_preexec

PROMPT='${_akr_l1}
${_akr_l2} '
RPROMPT=''
