shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=age-v1.4.0-linux-amd64.tar.gz
            digest=63d2f666efd5456eff86c956449ecb322f2b6eb6c5a5af4714ebb318650867cd
            ;;
        Linux:aarch64|Linux:arm64)
            asset=age-v1.4.0-linux-arm64.tar.gz
            digest=2d6f8a8c3eb30f365103993601a71fce71e57eeccf6a4c43c42192f899eab436
            ;;
        Darwin:x86_64)
            asset=age-v1.4.0-darwin-amd64.tar.gz
            digest=1e85787809b37cd1917f67029f47f47ee9c9940545beb1f60e08ee5feac3fade
            ;;
        Darwin:arm64)
            asset=age-v1.4.0-darwin-arm64.tar.gz
            digest=4df1e454ac5385da12332df159e74c1c834cd59aac80dc084d0dcac3a9ce4876
            ;;
        *) printf '%s\n' 'No age release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" age \
        "https://github.com/FiloSottile/age/releases/download/v1.4.0/$asset" "$digest" age/age age/age-keygen
)
