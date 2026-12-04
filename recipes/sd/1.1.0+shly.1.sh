shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=sd-v1.1.0-x86_64-unknown-linux-musl.tar.gz
            digest=02f00f4777d43e8e95b7b8d49e1a0d6e502fed4b8e79c1c8b8063857a30caa2e
            ;;
        Linux:aarch64|Linux:arm64)
            asset=sd-v1.1.0-aarch64-unknown-linux-musl.tar.gz
            digest=ec8c93c0533ff21f4851d11566808d4082544baf063d9b96ea77c27e98b7cd99
            ;;
        Darwin:x86_64)
            asset=sd-v1.1.0-x86_64-apple-darwin.tar.gz
            digest=1fca1e9c91813a8aac6821063c923107ba0f66a83309e095edcd3b202f67f97e
            ;;
        Darwin:arm64)
            asset=sd-v1.1.0-aarch64-apple-darwin.tar.gz
            digest=4bd3c09226376ca0a1d69589c91e86276fae36c5fbaaee669afce583f6682030
            ;;
        *) printf '%s\n' 'No sd release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" sd \
        "https://github.com/chmln/sd/releases/download/v1.1.0/$asset" "$digest" "$directory/sd"
)
