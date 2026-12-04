shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=bottom_x86_64-unknown-linux-musl.tar.gz
            digest=c66d6a0148102f107800919cd0ff6cce8767ae998f3c954b72e37a7f769e3ae2
            ;;
        Linux:aarch64|Linux:arm64)
            asset=bottom_aarch64-unknown-linux-musl.tar.gz
            digest=78e03e96d02e946be1f94066cd78f1adc3bb8c0db5f53fdf24d70a3ab351e05c
            ;;
        Darwin:x86_64)
            asset=bottom_x86_64-apple-darwin.tar.gz
            digest=6a7f5e32fc2c272256ad5c77aa8aaede02e1e86cf3ba4715acb894d3d6d5b361
            ;;
        Darwin:arm64)
            asset=bottom_aarch64-apple-darwin.tar.gz
            digest=6d83c9eba811dd139392fa5b04baa75225c6aa120dad36a070e636660db023fd
            ;;
        *) printf '%s\n' 'No bottom release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" bottom \
        "https://github.com/ClementTsang/bottom/releases/download/0.15.0/$asset" "$digest" btm || exit $?
    if [ ! -e "$1/bin/btm" ] && [ ! -L "$1/bin/btm" ]; then
        ln -s bottom "$1/bin/btm"
    fi
)
