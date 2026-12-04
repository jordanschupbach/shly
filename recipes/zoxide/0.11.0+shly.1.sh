shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=zoxide-0.11.0-x86_64-unknown-linux-musl.tar.gz
            digest=566b8401ac2bf1bb8e3c7f823fc7061624b86ad330862ba99bcebd478dce19b0
            ;;
        Linux:aarch64|Linux:arm64)
            asset=zoxide-0.11.0-aarch64-unknown-linux-musl.tar.gz
            digest=e45793bd38b9ef8aedfda080180a8e34a34ff09a66b0c01f4c610d7ef0ee1bf5
            ;;
        Darwin:x86_64)
            asset=zoxide-0.11.0-x86_64-apple-darwin.tar.gz
            digest=e14c3f17aa93ff5b4478c96ed46fe364b3723a342c8cb2d9255c94b02f75ed76
            ;;
        Darwin:arm64)
            asset=zoxide-0.11.0-aarch64-apple-darwin.tar.gz
            digest=9839424d03dd917b1042f5a2382d23f8681d190542a3983c81a653265db3b1a8
            ;;
        *) printf '%s\n' 'No zoxide release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" zoxide \
        "https://github.com/ajeetdsouza/zoxide/releases/download/v0.11.0/$asset" "$digest" zoxide
)
