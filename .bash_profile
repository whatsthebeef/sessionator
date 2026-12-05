## Ahoy ##################################################### BASH CONFIG ##########################################

##### Keys
export DEV=${HOME}/dev
export AWS_DEFAULT_REGION=us-east-1

##### Initializations (must run before PATH so their paths are available)

BASH_SILENCE_DEPRECATION_WARNING=1
export BASH_SILENCE_DEPRECATION_WARNING

[ -x /opt/homebrew/bin/brew ] && eval "$(/opt/homebrew/bin/brew shellenv)"

export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion

[[ -s "$HOME/.rvm/scripts/rvm" ]] && source "$HOME/.rvm/scripts/rvm" # Load RVM into a shell session *as a function*

##### Path

PATH=${HOMEBREW_PREFIX}/opt/gnu-sed/libexec/gnubin:${PATH}
PATH=/usr/local/bin:${PATH}
PATH=${HOME}/.local/bin:${PATH}
PATH=${PATH}:${HOME}/.rvm/bin # Add RVM to PATH for scripting
PATH=${ANDROID_HOME}/platform-tools:${PATH}
PATH="$HOME/.yarn/bin:$HOME/.config/yarn/global/node_modules/.bin:$PATH"
[ -d /opt/homebrew/bin ] && PATH=/opt/homebrew/bin:$PATH
[ -d /opt/homebrew/opt/openjdk/bin ] && PATH="/opt/homebrew/opt/openjdk/bin:$PATH"
[ -d /opt/homebrew/opt/libpq/bin ] && PATH="/opt/homebrew/opt/libpq/bin:$PATH"
PATH="$HOME/.config/scripts:$PATH"
[ -d "/Applications/Codex.app/Contents/Resources" ] && PATH="/Applications/Codex.app/Contents/Resources:$PATH"

export PATH

##### Env Variables

export PL_ENV=dev

export DL=${HOME}/Downloads
export VIMHOME=${HOME}/.configs/nvim

export SHELL_SESSION_HISTORY=0

export MYVIFMRC=${HOME}/.vifmrc

export EDITOR=nvim

export MYSHELL=$(ps $$ | awk 'NR>1 {print $5}')

##### Config

# cd ~/dev/pocketlab-notebook

# avoid duplicates..
export HISTCONTROL=ignoredups:erasedups

# append history entries.. (true so it is ignored)
shopt -s histappend || true

# After each command, save and reload history
PROMPT_COMMAND="history -a; history -c; history -r"

# don't set resource limits
ulimit -n unlimited 2>/dev/null || true

# Vim in bash
if [[ $MYSHELL =~ bash ]];
then
  set -o vi
elif [[ $MYSHELL =~ zsh ]];
then
  bindkey -v
else
  set -o vi
fi

##### Aliases

alias vim='nvim'
alias vimdiff='nvim -d'

### Config files
alias cb="vim ${HOME}/.bash_profile"
alias ct="vim ${HOME}/.tmux.conf"
alias cv="vim ${HOME}/.config/nvim/init.lua"
alias cvf="vim ${HOME}/.vifmrc"
alias chs="vim ${HOME}/.hammerspoon/init.lua"

alias cbr="source ${HOME}/.bash_profile"
alias ctr="tmux source-file ${HOME}/.tmux.conf"
alias cvfr="source ${HOME}/.vifmrc"

alias rmcon="ssh -o ServerAliveInterval=60 -o ServerAliveCountMax=10 roger@mushroom"
export SSTOR_DEFAULT_HOST=roger@mushroom

alias python="python3"

# sstor-aws <profile> [<env>]: sign in and export AWS_PROFILE/PL_ENV into this shell (a script can't change its caller's)
sstor-aws() {
  case " $* " in
    *" --resolve "*|*" --list "*|*" -h "*|*" --help "*) command sstor-aws "$@" ;;
    *) local out; out="$(command sstor-aws "$@")" && eval "$out" ;;
  esac
}

##### Styles

if [[ $MYSHELL =~ bash ]]; then
  PS1="\[\033[01;32m\]\u\[\033[01;34m\]::\[\033[01;31m\]\h \[\033[00;34m\]{ \[\033[01;34m\]\w \[\033[00;34m\]}\[\033[01;32m\]-> \[\033[00m\]"
fi

# http://linuxgazette.net/137/anonymous.html
cursor_style_default=0 # hardware cursor (blinking)
cursor_style_invisible=1 # hardware cursor (blinking)
cursor_style_underscore=2 # hardware cursor (blinking)
cursor_style_lower_third=3 # hardware cursor (blinking)
cursor_style_lower_half=4 # hardware cursor (blinking)
cursor_style_two_thirds=5 # hardware cursor (blinking)
cursor_style_full_block_blinking=6 # hardware cursor (blinking)
cursor_style_full_block=16 # software cursor (non-blinking)

cursor_background_black=0 # same color 0-15 and 128-infinity
cursor_background_blue=16 # same color 16-31
cursor_background_green=32 # same color 32-47
cursor_background_cyan=48 # same color 48-63
cursor_background_red=64 # same color 64-79
cursor_background_magenta=80 # same color 80-95
cursor_background_yellow=96 # same color 96-111
cursor_background_white=112 # same color 112-127

cursor_styles="\e[?${cursor_style_full_block};${cursor_foreground_black};${cursor_background_green};c" # only seems to work in tty

##### Rails

[ -x /opt/homebrew/opt/postgresql@14/bin/postgres ] && alias mypgsql="/opt/homebrew/opt/postgresql@14/bin/postgres -D /opt/homebrew/var/postgresql@14 -U postgres"

##### Node

# nodejs
nvm use 24 > /dev/null 2>&1

##### Git (symlinked from repo by install.sh)

# Added by Antigravity
export PATH="/Users/john/.antigravity/antigravity/bin:$PATH"
