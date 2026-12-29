# .zshrc
# /etc/zshrc (sourced before this file) already loads /etc/profile.d

# User specific environment (-U drops duplicate entries)
typeset -U path PATH
path=("$HOME/.local/bin" "$HOME/bin" $path)
export PATH

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_DUPS HIST_IGNORE_SPACE

# Allow "# comments" at the prompt, like bash
setopt INTERACTIVE_COMMENTS

# Completion: arrow-key menu, case-insensitive
autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

# Keys: emacs mode, plus Home/End/Delete, Ctrl+arrows and prefix history search
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[H' beginning-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[OF' end-of-line
bindkey '^[[3~' delete-char
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# Prompt: user@host dir, then green/red % depending on the last exit status
PROMPT='%F{cyan}%n@%m%f %F{blue}%~%f %(?.%F{green}.%F{red})%#%f '

# User specific aliases and functions
if [[ -d ~/.zshrc.d ]]; then
    for rc in ~/.zshrc.d/*(N.); do
        source "$rc"
    done
    unset rc
fi

# Plugins (syntax highlighting must be loaded last)
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    [[ -r /usr/share/$plugin/$plugin.zsh ]] && source /usr/share/$plugin/$plugin.zsh
done
unset plugin

fastfetch
