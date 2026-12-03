#!/bin/sh

# Keep installer settings local when invoked from the README command.
(
    shly_add_startup_hooks() {
        startup_file=$1
        if [ ! -f "$startup_file" ] && { [ -e "$startup_file" ] || [ -L "$startup_file" ]; }; then
            printf 'Cannot update shell startup file %s\n' "$startup_file" >&2
            return 1
        fi
        for hook in "$library_hook" "$command_hook"; do
            if [ -f "$startup_file" ]; then
                grep -F -x -q -e "$hook" "$startup_file"
                case $? in
                    0) continue ;;
                    1) ;;
                    *) return 1 ;;
                esac
            fi
            printf '\n%s\n' "$hook" >> "$startup_file" || return 1
        done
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
    trap 'rm -f "$staging/shly.sh" "$staging/shly"; rmdir "$staging"' 0
    trap 'exit 1' HUP INT TERM

    for file in shly.sh shly; do
        url=https://raw.githubusercontent.com/jordanschupbach/shly/main/src/$file
        if command -v curl >/dev/null 2>&1; then
            curl -q --proto '=https' --proto-redir '=https' -fsSL -o "$staging/$file" "$url" || exit 1
        else
            wget -O "$staging/$file" "$url" || exit 1
        fi
        if [ ! -s "$staging/$file" ] || ! sh -n "$staging/$file"; then
            printf 'The downloaded %s script is empty or invalid.\n' "$file" >&2
            exit 1
        fi
    done
    chmod u+x "$staging/shly" && mv -f "$staging/shly.sh" "$staging/shly" "$install_dir/" || exit 1

    # Resolve HOME when the startup file runs.
    # shellcheck disable=SC2016
    library_hook='if [ -r "$HOME/.local/share/shly/shly.sh" ]; then . "$HOME/.local/share/shly/shly.sh"; fi # shly'
    # shellcheck disable=SC2016
    command_hook='case ":${PATH-}:" in *":$HOME/.local/share/shly:"*) ;; *) export PATH="$HOME/.local/share/shly${PATH+:$PATH}" ;; esac # shly command'
    login_shell=${SHELL-}
    case ${login_shell##*/} in
        bash)
            profile=$HOME/.profile
            if [ -f "$HOME/.bash_profile" ] && [ -r "$HOME/.bash_profile" ]; then
                profile=$HOME/.bash_profile
            elif [ -f "$HOME/.bash_login" ] && [ -r "$HOME/.bash_login" ]; then
                profile=$HOME/.bash_login
            fi
            shly_add_startup_hooks "$HOME/.bashrc" && shly_add_startup_hooks "$profile" || exit 1
            ;;
        zsh) shly_add_startup_hooks "${ZDOTDIR:-$HOME}/.zshrc" || exit 1 ;;
        *) shly_add_startup_hooks "$HOME/.profile" || exit 1 ;;
    esac

    printf 'Installed shly at %s/shly.sh\n' "$install_dir"
) && {
    # shellcheck source=src/shly.sh
    . "$HOME/.local/share/shly/shly.sh" && {
        # shellcheck disable=SC2031
        case :${PATH-}: in
            *":$HOME/.local/share/shly:"*) ;;
            *) export PATH="$HOME/.local/share/shly${PATH+:$PATH}" ;;
        esac
    }
}
