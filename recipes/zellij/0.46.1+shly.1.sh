shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=zellij-x86_64-unknown-linux-musl.tar.gz
            digest=1633211357c236053b51d1ae6415c23f7ff71aaae8e087315e499ceca1b17fa4
            ;;
        Linux:aarch64|Linux:arm64)
            asset=zellij-aarch64-unknown-linux-musl.tar.gz
            digest=5371af1eae34a22da0fdc0a2d4c4bff648e3e75345adb341f14d93d678487c5c
            ;;
        Darwin:x86_64)
            asset=zellij-x86_64-apple-darwin.tar.gz
            digest=39230d4f8306643c6051e76884bb5b1f038e0d41291862da62c9b1830c9a1504
            ;;
        Darwin:arm64)
            asset=zellij-aarch64-apple-darwin.tar.gz
            digest=97ace8e179b98576debd963870424cf208e1ef4fc9bd6180e3c73ff1d798087d
            ;;
        *) printf '%s\n' 'No zellij release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" zellij \
        "https://github.com/zellij-org/zellij/releases/download/v0.46.1/$asset" "$digest" zellij
)
