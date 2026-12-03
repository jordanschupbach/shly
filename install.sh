#!/bin/sh

# Keep installer settings local when invoked from the README command.
(
    shly_add_startup_hook() {
        startup_file=$1
        if [ -f "$startup_file" ]; then
            grep -F -x -q -e "$hook" "$startup_file"
            case $? in
                0) return 0 ;;
                1) ;;
                *) return 1 ;;
            esac
        elif [ -e "$startup_file" ] || [ -L "$startup_file" ]; then
            printf 'Cannot update shell startup file %s\n' "$startup_file" >&2
            return 1
        fi
        printf '\n%s\n' "$hook" >> "$startup_file"
    }

    case ${HOME-} in
        /*) ;;
        *) printf '%s\n' 'Set HOME to an absolute path before installing shly.' >&2; exit 1 ;;
    esac

    umask 077
    install_dir=$HOME/.local/share/shly
    staging=$install_dir/.install
    mkdir -p "$install_dir" || exit 1
    if ! mkdir "$staging"; then
        printf 'Could not create the shly installation staging directory %s\n' "$staging" >&2
        exit 1
    fi
    trap 'rm -f "$staging/shly.sh"; rmdir "$staging"' 0
    trap 'exit 1' HUP INT TERM

    url=https://raw.githubusercontent.com/jordanschupbach/shly/main/src/shly.sh
    if command -v curl >/dev/null 2>&1; then
        curl -q --proto '=https' --proto-redir '=https' -fsSL -o "$staging/shly.sh" "$url" || exit 1
    else
        wget -O "$staging/shly.sh" "$url" || exit 1
    fi
    if [ ! -s "$staging/shly.sh" ] || ! sh -n "$staging/shly.sh"; then
        printf '%s\n' 'The downloaded shly script is empty or invalid.' >&2
        exit 1
    fi
    mv -f "$staging/shly.sh" "$install_dir/" || exit 1

    # Resolve HOME when the startup file runs.
    # shellcheck disable=SC2016
    hook='if [ -r "$HOME/.local/share/shly/shly.sh" ]; then . "$HOME/.local/share/shly/shly.sh"; fi # shly'
    login_shell=${SHELL-}
    case ${login_shell##*/} in
        bash)
            profile=$HOME/.profile
            if [ -f "$HOME/.bash_profile" ] && [ -r "$HOME/.bash_profile" ]; then
                profile=$HOME/.bash_profile
            elif [ -f "$HOME/.bash_login" ] && [ -r "$HOME/.bash_login" ]; then
                profile=$HOME/.bash_login
            fi
            shly_add_startup_hook "$HOME/.bashrc" && shly_add_startup_hook "$profile" || exit 1
            ;;
        zsh) shly_add_startup_hook "${ZDOTDIR:-$HOME}/.zshrc" || exit 1 ;;
        *) shly_add_startup_hook "$HOME/.profile" || exit 1 ;;
    esac

    printf 'Installed shly at %s/shly.sh\n' "$install_dir"
) && {
    # shellcheck source=src/shly.sh
    . "$HOME/.local/share/shly/shly.sh"
}
