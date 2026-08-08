# vim: set foldmethod=marker:

# Environment variables {{{
export BROWSER=helium
export EDITOR=nvim
export GOPATH=$HOME/.go
export MANPAGER="nvim +Man!"
export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
export VISUAL="$EDITOR"

# for rocm
export ROCM_PATH=$HOME/.rocm/install
export LD_LIBRARY_PATH=$ROCM_PATH/lib
export HIP_VISIBLE_DEVICES=0
export ROCR_VISIBLE_DEVICES=0
# }}}

# PATH {{{
prepend_path() {
  [[ -d $1 && :$PATH: != *:$1:* ]] && PATH="$1${PATH:+:$PATH}"
}
append_path() {
  [[ -d $1 && :$PATH: != *:$1:* ]] && PATH="${PATH:+$PATH:}$1"
}

prepend_path "$HOME/.local/bin"
prepend_path "$HOME/.local/doxygen/bin"
append_path "$GOPATH/bin"
append_path "$HOME/.odin"
append_path "$ROCM_PATH/bin"
append_path "$HOME/.llamacpp/build/bin"
# }}}

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Prompt {{{
source "$HOME/.liquidprompt/liquidprompt"

shopt -s autocd cdspell
# }}}

# Aliases {{{
alias grep="grep --color=auto"
alias ls="ls --color=auto"
alias open="xdg-open"
# alias rm="trash-put"
alias zd="lazydocker"
alias zg="lazygit"
alias zgd='lazygit --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"'
alias zgp='lazygit --work-tree="$HOME/.password-store/"'

oil() {
    nvim "${1:-.}"
}
# }}}

