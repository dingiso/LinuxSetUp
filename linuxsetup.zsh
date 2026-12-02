# Managed by LinuxSetUp: SetUp.sh copies this file (linuxsetup.zsh in the repo) to ~/.config/zsh/linuxsetup.zsh
# and adds one "source" line to the end of ~/.zshrc. Don't edit the installed copy;
# put machine-specific settings in ~/.zshrc itself.

ZPLUG=~/.zsh
ZCACHE=~/.cache/zsh
[[ -d $ZCACHE ]] || mkdir -p $ZCACHE
typeset -U path
path=(~/.local/bin $path)

# ---------- history ----------
HISTFILE=~/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history share_history hist_ignore_all_dups hist_ignore_space \
       hist_reduce_blanks hist_verify

# ---------- misc options & aliases ----------
setopt auto_cd auto_pushd pushd_ignore_dups pushd_silent interactive_comments no_beep
alias ..='cd ..'
alias ...='cd ../..'
alias d='dirs -v | head -10'
alias ls='ls --color=auto'
alias ll='ls -lh'
alias la='ls -lAh'
alias grep='grep --color=auto'
# a few of oh-my-zsh's git aliases
alias g='git'
alias ga='git add'
alias gc='git commit -v'
alias gco='git checkout'
alias gd='git diff'
alias gst='git status'
alias gl='git pull'
alias gp='git push'
alias glog='git log --oneline --decorate --graph'

# ---------- completion (full check at most once a day) ----------
zmodload zsh/complist
autoload -Uz compinit
for _dump in ~/.zcompdump(N.mh+24); do compinit; done
compinit -C
unset _dump
[[ -n $LS_COLORS ]] || eval "$(dircolors -b)"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path $ZCACHE
bindkey -M menuselect '^[[Z' reverse-menu-complete

# ---------- key bindings ----------
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search     # Up: prefix history search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word                 # Ctrl-Right
bindkey '^[[1;5D' backward-word                # Ctrl-Left

# cache the output of "<tool> init" scripts; regenerate when the binary changes
_cache_source() {
  local name=$1; shift
  local f=$ZCACHE/$name.zsh bin=$commands[$1]
  [[ -n $bin ]] || return 0
  if [[ ! -s $f || $bin -nt $f ]]; then
    "$@" >| $f 2>/dev/null || { rm -f $f; return 1 }
  fi
  source $f
}

# ---------- fzf (Ctrl-R history, Ctrl-T files, Alt-C cd) ----------
export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
# `fzf --zsh` needs fzf >= 0.48; fall back to the script shipped by apt's fzf
_cache_source fzf fzf --zsh || source /usr/share/doc/fzf/examples/key-bindings.zsh 2>/dev/null

# ---------- starship prompt (config: ~/.config/starship.toml) ----------
_cache_source starship starship init zsh --print-full-init

# ---------- zsh-autosuggestions ----------
ZSH_AUTOSUGGEST_STRATEGY=(history)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=20
ZSH_AUTOSUGGEST_MANUAL_REBIND=1   # faster; widgets are all defined above
source $ZPLUG/zsh-autosuggestions/zsh-autosuggestions.zsh

# ---------- zoxide (must be last) ----------
_cache_source zoxide zoxide init zsh
