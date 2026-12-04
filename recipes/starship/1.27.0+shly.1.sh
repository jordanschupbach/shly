shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=starship-x86_64-unknown-linux-musl.tar.gz
            digest=10c8eb4cb3b761d9bf59ea828444c2dab36c900b7d69a69e08814b286969df89
            ;;
        Linux:aarch64|Linux:arm64)
            asset=starship-aarch64-unknown-linux-musl.tar.gz
            digest=341f5cbf24699fa0b27ec88965ad25f862ea09e15d35a543fd6ffdff1d2aa00d
            ;;
        Darwin:x86_64)
            asset=starship-x86_64-apple-darwin.tar.gz
            digest=344e4d38787e0aa86dd522ae5462e6fb6da1227691f81a79ffed480a4563ccb3
            ;;
        Darwin:arm64)
            asset=starship-aarch64-apple-darwin.tar.gz
            digest=5362da8cb2928f98f3ce0ffda697cf0f8de70081db000dae316d6d3a404f6cf0
            ;;
        *) printf '%s\n' 'No starship release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" starship \
        "https://github.com/starship/starship/releases/download/v1.27.0/$asset" "$digest" starship
)
