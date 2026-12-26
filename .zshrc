# =============================================================================
# ZSH Configuration - Master Architect Edition
# =============================================================================

# History Config
# PATH without duplicates (nested shells, repeated exports)
typeset -U path PATH

HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt appendhistory
setopt sharehistory
setopt hist_ignore_all_dups
setopt hist_ignore_space      # commands starting with a space are not saved
setopt hist_reduce_blanks

# Emacs bindings
bindkey -e

# Home / End / Delete / Ctrl+arrows (kitty sends xterm sequences; emacs mode lacks them)
bindkey '^[[H'    beginning-of-line
bindkey '^[[F'    end-of-line
bindkey '^[[1~'   beginning-of-line
bindkey '^[[4~'   end-of-line
bindkey '^[[3~'   delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[1;3C' forward-word
bindkey '^[[1;3D' backward-word
bindkey '^H'      backward-kill-word          # Ctrl+Backspace
bindkey '^[[3;5~' kill-word                   # Ctrl+Delete

# Completion: cached dump (full rebuild at most once a day), menu, case-insensitive
autoload -Uz compinit
() {
    local dump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
    [[ -d ${dump:h} ]] || mkdir -p "${dump:h}"
    setopt local_options extended_glob
    if [[ -n $dump(#qN.mh+24) ]]; then
        compinit -d "$dump"
    else
        compinit -C -d "$dump"
    fi
}
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' use-cache yes
zstyle ':completion:*' cache-path "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompcache"

# =============================================================================
# ALIASLAR (Super Developer Commands)
# =============================================================================
# Eza (ls o'rniga zamonaviy va chiroyli ikonkalik ro'yxat)
alias ls="eza -a --icons=auto --group-directories-first"
alias ll="eza -la --icons=auto --group-directories-first"
alias l="eza -l --icons=auto --group-directories-first"
alias tree="eza --tree --icons=auto"

# Tezkor harakatlanish
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias cd="z"
alias cdi="zi"

# Dasturchilar uchun
alias vim="nvim"
alias c="clear"
alias grep="grep --color=auto"
alias myip="curl http://ipecho.net/plain; echo"

# Tizimni yangilash (Parolni kiritmasdan tezkor update)
alias update="sudo pacman -Syu"

# Git uchun tezkor aliaslar
alias gs="git status"
alias ga="git add ."
alias gc="git commit -m"
alias gp="git push"

# =============================================================================
# Plugins & Initialization
# =============================================================================
# Autosuggestions: history first, then completion; Ctrl+Space accepts. Skip long pastes.
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=200
ZSH_HIGHLIGHT_MAXLENGTH=300
bindkey '^ ' autosuggest-accept

# fzf: fd instead of find (fast, honours .gitignore); same palette as the terminal
_fde_fd_ex="--exclude .git --exclude node_modules --exclude .cache --exclude .npm --exclude .cargo/registry --exclude .rustup --exclude .local/share/Trash"
export FZF_DEFAULT_COMMAND="fd --type f --hidden --follow $_fde_fd_ex"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type d --hidden --follow $_fde_fd_ex"
unset _fde_fd_ex
export FZF_DEFAULT_OPTS='--height=40% --layout=reverse --border=sharp --info=inline --color=16'

# kitty: make ssh carry terminfo/shell integration so remote hosts do not choke on xterm-kitty
[[ $TERM == xterm-kitty ]] && alias ssh='kitten ssh'

[ -f /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh ] && source /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh

# Initialize Zoxide (Smarter cd)
eval "$(zoxide init zsh)"

# Initialize Starship (Cross-shell prompt)
eval "$(starship init zsh)"

# Blank line between prompts, but not above the first one (starship add_newline would add it there too)
_fde_first_prompt=1
_fde_prompt_gap() { if (( _fde_first_prompt )); then _fde_first_prompt=0; else print; fi }
autoload -Uz add-zsh-hook
add-zsh-hook precmd _fde_prompt_gap

# Terminal ochilganda Arch logotipi bilan tizim ma'lumotlarini chiqarish
# fastfetch # commented out for cleaner terminal startup

# =============================================================================
# TUI Qurollari (Professional Workflow)
# =============================================================================
alias lg="lazygit"
alias ld="lazydocker"
alias lsql="lazysql"

# Standart quruq "cat" o'rniga rangli va tartibli "bat" ni ulaymiz
alias cat="bat --style=plain --paging=never"

# FZF yordamida tezkor qidiruv va faylning ichini yon tomonda (preview) ko'rish
alias f="fzf --preview 'bat --color=always --style=numbers --line-range=:500 {}'"

# FZF klaviatura qisqartmalari (Ctrl+R = tarixni qidirish, Ctrl+T = fayllarni qidirish)
[ -f /usr/share/fzf/key-bindings.zsh ] && source /usr/share/fzf/key-bindings.zsh
[ -f /usr/share/fzf/completion.zsh ] && source /usr/share/fzf/completion.zsh
[ -f ~/.zshrc_custom ] && source ~/.zshrc_custom
export PATH="$HOME/.local/bin:$PATH"
[ -f ~/.zshrc_secrets ] && source ~/.zshrc_secrets

# Antigravity Toolkit: Auto API Key Switcher
agy-rotate() {
    if [ "$1" = "--add" ]; then
        python3 ~/.local/bin/agy-rotate-helper.py --add
        return
    fi
    
    OUTPUT=$(python3 ~/.local/bin/agy-rotate-helper.py)
    if [[ $OUTPUT == *"ECHO_ERROR"* ]]; then
        echo "⚠️ Xatolik: Hali API kalitlar qo'shilmagan."
        echo "Iltimos, kalit qo'shish uchun 'agy-rotate --add' komandasini ishlating."
        return
    fi
    
    NEW_KEY=$(echo "$OUTPUT" | grep "ECHO_KEY:" | cut -d":" -f2-)
    EMAIL=$(echo "$OUTPUT" | grep "ECHO_EMAIL:" | cut -d":" -f2-)
    
    export GEMINI_API_KEY="$NEW_KEY"
    echo -e "\033[1;32m✅ Muvaffaqiyatli! \033[0m"
    echo -e "Hozirgi faol akkaunt: \033[1;36m$EMAIL\033[0m"
}


# Antigravity: Auto-load active API key (jq instead of python3: saves ~45 ms per shell)
if command -v jq >/dev/null 2>&1 && [[ -r ~/.gemini/api_keys.json ]]; then
    GEMINI_API_KEY=$(jq -r '.keys[(.current_index // 0)].key // empty' ~/.gemini/api_keys.json 2>/dev/null)
    [[ -n $GEMINI_API_KEY ]] && export GEMINI_API_KEY || unset GEMINI_API_KEY
fi

alias chats="agy-sessions"

# zsh-syntax-highlighting must be sourced at the end of .zshrc
[ -f /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && source /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# opencode
export PATH=/home/farrukh/.opencode/bin:$PATH

# Personal coach (separate folder, own CLAUDE.md and memory)
alias coach='cd ~/Coach && claude'
