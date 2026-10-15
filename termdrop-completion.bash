# bash completion for termdrop
# Install: copy to ~/.local/share/bash-completion/completions/ or source from ~/.bashrc

_termdrop()
{
    local cur prev opts
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    opts="toggle show hide init fullscreen opacity height width edge align ontop reset status version reload doctor screenshot screenrecord install-keys remove-keys"

    case "$prev" in
        opacity|height|width)
            COMPREPLY=( $(compgen -W "up down set" -- "$cur") )
            return 0
            ;;
        edge)
            COMPREPLY=( $(compgen -W "top bottom toggle" -- "$cur") )
            return 0
            ;;
        align)
            COMPREPLY=( $(compgen -W "left center right" -- "$cur") )
            return 0
            ;;
        termdrop)
            COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
            return 0
            ;;
    esac

    if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "--help --version" -- "$cur") )
    else
        COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
    fi
    return 0
}

complete -F _termdrop termdrop
