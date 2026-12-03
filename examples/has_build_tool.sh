#!/bin/sh

(
    # When sourced, $0 still names the calling shell or script.
    case ${0##*/} in
        has_build_tool.sh) library="$(dirname "$0")/../src/shly.sh" ;;
        *) library=./src/shly.sh ;;
    esac
    . "$library" || exit 1

    for tool in make cmake; do
        if shly_has_executable "$tool"; then
            printf '%s is available on PATH.\n' "$tool"
        else
            printf '%s is unavailable on PATH.\n' "$tool"
        fi
    done
)
