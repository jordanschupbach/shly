shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=just-1.59.0-x86_64-unknown-linux-musl.tar.gz
            digest=409044617b6f06517c1035e55ca38c8c856ff8b650e41bc2aa1ef82d5903a23e
            ;;
        Linux:aarch64|Linux:arm64)
            asset=just-1.59.0-aarch64-unknown-linux-musl.tar.gz
            digest=23871b1702bfd550fb5f901778fd4290ecf2ee034a45a889fbe96d89b188086d
            ;;
        Darwin:x86_64)
            asset=just-1.59.0-x86_64-apple-darwin.tar.gz
            digest=036ead9df9bc31dbae9934ae3b4236ed124d0bafcffd33439460ae084d5c9cb7
            ;;
        Darwin:arm64)
            asset=just-1.59.0-aarch64-apple-darwin.tar.gz
            digest=6574cea774ed4cae12e24b6aa11857de33e80dab4667cf628fd5840df96a2a9d
            ;;
        *) printf '%s\n' 'No just release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" just \
        "https://github.com/casey/just/releases/download/1.59.0/$asset" "$digest" just
)
