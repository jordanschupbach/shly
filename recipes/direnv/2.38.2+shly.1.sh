shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=direnv.linux-amd64
            digest=148820a187930d36ca6a204504e5cdb30d8396cd1a97e64c3b3f10d793c11247
            ;;
        Linux:aarch64|Linux:arm64)
            asset=direnv.linux-arm64
            digest=ec2a32dbe2f19dd085bd9315a1b4ea88b55ec288aa7eabe8723490baf466cb23
            ;;
        Darwin:x86_64)
            asset=direnv.darwin-amd64
            digest=91ad9ce96e156065ba2c751a7392ee748fa8e49b063e14d7203df6e957c212f9
            ;;
        Darwin:arm64)
            asset=direnv.darwin-arm64
            digest=30443c413e74614a53deb90234e9c97661b1041a0f4aca601ceb482a578ae8b6
            ;;
        *) printf '%s\n' 'No direnv release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" direnv \
        "https://github.com/direnv/direnv/releases/download/v2.38.2/$asset" "$digest"
)
