# vim: set foldmethod=marker:

# Environment variables {{{
export BROWSER="helium"
export EDITOR="nvim"
export VISUAL="$EDITOR"
export MANPAGER="nvim +Man!"
export GOPATH="$HOME/.go"
export RIPGREP_CONFIG_PATH="$HOME/.ripgreprc"
export HF_HOME="$HOME/.huggingface"
export PNPM_HOME="$HOME/.local/share/pnpm"
export ANDROID_HOME="$HOME/.android/Sdk"

# ROCm
export ROCM_PATH="$HOME/.rocm/install"
export LD_LIBRARY_PATH="$ROCM_PATH/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
# Uncomment to pin ROCm/HIP to a single GPU:
# export HIP_VISIBLE_DEVICES=0
# export ROCR_VISIBLE_DEVICES=0
# }}}

# PATH {{{
prepend_path() {
  [[ -d $1 && :$PATH: != *:$1:* ]] && PATH="$1${PATH:+:$PATH}"
}
append_path() {
  [[ -d $1 && :$PATH: != *:$1:* ]] && PATH="${PATH:+$PATH:}$1"
}

append_path "$HOME/.local/bin"
append_path "$PNPM_HOME/bin"
append_path "$GOPATH/bin"
append_path "$HOME/.odin"
append_path "$ROCM_PATH/bin"
append_path "$HOME/.llamacpp/llama-b10930"
append_path "$ANDROID_HOME/platform-tools"
append_path "$ANDROID_HOME/emulator"
# }}}

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

# Start a graphical session on a TTY login, before any display exists.
if [[ -z ${WAYLAND_DISPLAY:-} && -z ${DISPLAY:-} ]] &&
  [[ -t 0 && $(tty) == "/dev/tty1" ]]; then
  exec dbus-run-session niri --session
fi

# Prompt and shell options {{{
if [[ -r "$HOME/.liquidprompt/liquidprompt" ]]; then
  source "$HOME/.liquidprompt/liquidprompt"
fi

shopt -s autocd cdspell
# }}}

# Aliases {{{
alias grep="grep --color=auto"
alias ls="ls --color=auto"
alias open="xdg-open"
# alias rm="trash-put"

alias oc="opencode"
alias zd="lazydocker"
alias zg="lazygit"
alias zgd='lazygit --git-dir="$HOME/.dotfiles/" --work-tree="$HOME"'
alias zgp='lazygit --work-tree="$HOME/.password-store/"'

alias g="git status"
alias gs="git switch"
alias gb="git branch"

alias icat="kitten icat"

oil() {
  nvim "${1:-.}"
}
# }}}
