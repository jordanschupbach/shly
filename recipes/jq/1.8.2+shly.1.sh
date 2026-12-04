shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=jq-linux-amd64
            digest=b1c22172dd303f3be49e935aa56aa48a8b7a46e0bc838b4997d3bb451495870f
            ;;
        Linux:aarch64|Linux:arm64)
            asset=jq-linux-arm64
            digest=8b85c817833814ddca00a144c33705546355afccf0cf39b188f3cdb48b852309
            ;;
        Darwin:x86_64)
            asset=jq-macos-amd64
            digest=e94b266e3c26690550006abe63152b782280f4e14374accdf04cbde844f00bc0
            ;;
        Darwin:arm64)
            asset=jq-macos-arm64
            digest=2d75340ba57a4b4b4c8708a21c2dc8e958a48aaa8bba13b27f77f6e4c0eca07e
            ;;
        *) printf '%s\n' 'No jq release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" jq \
        "https://github.com/jqlang/jq/releases/download/jq-1.8.2/$asset" "$digest"
)
