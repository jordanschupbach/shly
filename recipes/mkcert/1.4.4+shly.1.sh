shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=mkcert-v1.4.4-linux-amd64
            digest=6d31c65b03972c6dc4a14ab429f2928300518b26503f58723e532d1b0a3bbb52
            ;;
        Linux:aarch64|Linux:arm64)
            asset=mkcert-v1.4.4-linux-arm64
            digest=b98f2cc69fd9147fe4d405d859c57504571adec0d3611c3eefd04107c7ac00d0
            ;;
        Darwin:x86_64)
            asset=mkcert-v1.4.4-darwin-amd64
            digest=a32dfab51f1845d51e810db8e47dcf0e6b51ae3422426514bf5a2b8302e97d4e
            ;;
        Darwin:arm64)
            asset=mkcert-v1.4.4-darwin-arm64
            digest=c8af0df44bce04359794dad8ea28d750437411d632748049d08644ffb66a60c6
            ;;
        *) printf '%s\n' 'No mkcert release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" mkcert \
        "https://github.com/FiloSottile/mkcert/releases/download/v1.4.4/$asset" "$digest"
)
