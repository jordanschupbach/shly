shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=fd-v10.5.2-x86_64-unknown-linux-musl.tar.gz
            digest=7e2d07fa2b8807642aaec67b7e2972a9fbe4db26fcb340a7372392db42b26694
            ;;
        Linux:aarch64|Linux:arm64)
            asset=fd-v10.5.2-aarch64-unknown-linux-musl.tar.gz
            digest=63ea52cb31586e6d98efa2f06d73d542f16c7d0c4af0f07b579aaf9714cf907a
            ;;
        Darwin:x86_64)
            asset=fd-v10.5.2-x86_64-apple-darwin.tar.gz
            digest=0f02e6000a8c896cd254cf4dccc7da1e604e77a32c6783609eed5e4cb07785e3
            ;;
        Darwin:arm64)
            asset=fd-v10.5.2-aarch64-apple-darwin.tar.gz
            digest=81bf98a16d3d7230e4a9123fcede243d71ea31a577113476ed43f1cdf4773162
            ;;
        *) printf '%s\n' 'No fd release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" fd \
        "https://github.com/sharkdp/fd/releases/download/v10.5.2/$asset" "$digest" "$directory/fd"
)
