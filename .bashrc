#!/bin/bash
# meleu's .bashrc
#################
# shellcheck disable=1090,1091,1094,2155

export PATH="${HOME}/bin:${HOME}/.local/bin:${PATH}"

# use psql from Homebrew
if [[ -d /home/linuxbrew/.linuxbrew/opt/libpq/bin ]]; then
  export PATH="/home/linuxbrew/.linuxbrew/opt/libpq/bin:$PATH"
fi

# remove duplications from the PATH
export PATH="$(echo -e "${PATH//:/\\n}" | sort -u | xargs | tr ' ' :)"

# If not running interactively, don't do anything
[[ "$-" != *i* ]] && return

# load bash-completion
source /usr/share/bash-completion/bash_completion

# using neovim
export EDITOR='nvim'
export VISUAL="$EDITOR"

# using bat as manpager (shows some colors that can improve readability)
export MANPAGER='sh -c "col --no-backspaces --spaces | bat --plain --language man"'
# make groff use overstrike instead of ANSI colors, for `col` above to work
# (the lack of this broke man rendering on Omarchy)
export MANROFFOPT='-c'

# Shell Options
###############################################################################

# Don't wait for job termination notification
# set -o notify

# Use case-insensitive filename globbing
# shopt -s nocaseglob

# check the window size after each command and update the values
# of LINES and COLUMNS
shopt -s checkwinsize

# History Options
###############################################################################
# https://meleu.sh/bash-history/

# HISTCONTROL options
# ignorespace - eliminates commands that begin with a space from history list.
# ignoredups - eliminate duplicate commands (from the current session)
# ignoreboth - Enable both ignoredups and ignorespace
# erasedups - eliminate duplicates from the whole list (I don't use it)
export HISTCONTROL=$HISTCONTROL${HISTCONTROL+:}ignoreboth

# ignore the following commands
export HISTIGNORE='ls:ls -lah:ll:history:pwd:htop:bg:fg:clear'

# show a timestamp in the history command output
export HISTTIMEFORMAT="%F %T$ "

# append last command to the history right before next prompt
[[ "${PROMPT_COMMAND[*]}" != *'history -a'* ]] \
  && export PROMPT_COMMAND+=('history -a')

# history length - see HISTSIZE and HISTFILESIZE in bash(1)
export HISTSIZE=10000
export HISTFILESIZE=20000

# make bash append rather than overwrite the history on disk
shopt -s histappend

# save all lines of a mult-line command in the same entry
shopt -s cmdhist

# Aliases
###############################################################################
[[ -f "${HOME}/.aliases" ]] && source "${HOME}/.aliases"

# Functions
###############################################################################
[[ -f "${HOME}/.bash_functions" ]] && source "${HOME}/.bash_functions"
[[ -f "${HOME}/.functions" ]] && source "${HOME}/.functions"

# Umask
###############################################################################
# /etc/profile sets 022, removing write perms to group + others.
# Set a more restrictive umask: i.e. no exec perms for others:
umask 027
# Paranoid: neither group nor others have any perms:
# umask 077

# Prompt
###############################################################################
# if in a git repository, shows the current branch
gitBranch() {
  ret="$?"
  branch="$(git branch --show-current 2> /dev/null)" && echo -n " [${branch}]"
  return "${ret}"
}

if [[ $USER == meleu ]]; then
  # PS1 "minimalistic" version:
  # /current/directory [branch]
  # $
  PS1='\n'
  PS1+='\[\033[01;34m\]'                        # blue
  PS1+='\w'                                     # working dir
  PS1+='\[\033[00m\]'                           # no color
  PS1+='$(gitBranch || echo "\[\033[01;31m\]")' # red if last command failed
  PS1+='\n\$ '
  PS1+='\[\033[00m\]' # no color

  # Here's an even more minimalistic prompt,
  # which is just the dollar sign, printed in red if last command failed
  # PS1='\n\[\033[01;31m\]\$ \[\033[00m\]'

else
  # I want this inside my devcontainers (where username != meleu)
  # user@host:[/directory (git-branch)]
  # $
  PS1=
  PS1='\[\033[01;32m\]' # green
  PS1+='\u@\h'          # user@host
  PS1+='\[\033[00m\]'   # no color
  PS1+=':'
  PS1+='\[\033[01;34m\]' # blue
  PS1+='\w'              # working directory
  PS1+='\[\033[00m\]'    # no color
  PS1+='$(gitBranch)\n\$ '
fi

# used this to make DevContainers work in VSCode
export BUILDX_BAKE_ENTITLEMENTS_FS=0

# exercism.io
###############################################################################
# bash completion
completionFile="${HOME}/.config/exercism/exercism_completion.bash"
[[ -f "${completionFile}" ]] && source "${completionFile}"

# always run all tests
# export BATS_RUN_SKIPPED=true

# glab autocompletion
# https://glab.readthedocs.io/
###############################################################################
# source "${HOME}/.config/glab-cli/glab-completion.bash"

# kubectl autocompletion
###############################################################################
# if 'kubectl' is present, enable autocompletion for bash
command -v kubectl > /dev/null \
  && source <(kubectl completion bash)

case "$OSTYPE" in
  "darwin"*) # MacOS
    # TODO: adicionar path pro Homebrew
    ;;
  *) # Linux (hopefully)
    # Homebrew config
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv 2> /dev/null)"
    # using mise-en-place: https://mise.jdx.dev/
    eval "$(mise activate bash 2> /dev/null)"
    export MISE_NODE_COREPACK=true
    ;;
esac

# zoxide - smarter cd command
# https://github.com/ajeetdsouze/zoxide
eval "$(zoxide init bash 2> /dev/null)"

# cheat: enable autocompletion
# export CHEAT_USE_FZF=true
# source "${HOME}/.config/cheat/cheat-completion.bash"

# if kubectx is installed, create a custom KUBECONFIG variable
list_kubeconfig() {
  local -r kubeconfig_files=(~/.kube/*.yml ~/.kube/*.yaml)
  local IFS=':'
  echo "${kubeconfig_files[*]}"
}

export KUBECONFIG="$(list_kubeconfig)"

# fzf
eval "$(fzf --bash 2> /dev/null)"

# trying ble.sh
# https://github.com/akinomyoga/ble.sh
source "${HOME}/.local/share/blesh/ble.sh" --noattach 2> /dev/null
[[ ! ${BLE_VERSION-} ]] || ble-attach

###################################################################
# herdr: name the pane "<foreground-app> - <cwd>"
###################################################################
if [[ -n "${HERDR_PANE_ID:-}" ]] && command -v herdr &> /dev/null; then
  __herdr_pane_name() {
    herdr pane rename "$HERDR_PANE_ID" "$1 - ${PWD/#$HOME/\~}" &> /dev/null
  }

  # before a command runs: use the first word of the command line (nvim, lazygit, claude...)
  __herdr_preexec() {
    local cmd="${1%% *}"
    __herdr_pane_name "${cmd##*/}"
  }

  # back at the prompt: the shell is the foreground app again
  __herdr_precmd() {
    __herdr_pane_name bash
  }

  blehook PREEXEC+=__herdr_preexec
  blehook PRECMD+=__herdr_precmd
fi
###################################################################

# Flyline - enhanced Bash experience
# NOTE: too fancy for my taste.
#
# if [[ -f ~/.local/lib/libflyline.so ]]; then
#   enable -f /home/meleu/.local/lib/libflyline.so flyline
#   source ~/.flyline.sh
# fi

# added after installing Rust via Omarchy menu
. "$HOME/.cargo/env"
