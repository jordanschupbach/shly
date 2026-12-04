shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=uv-x86_64-unknown-linux-musl.tar.gz
            digest=0161ae6528adaf5e9d4520bdbe8d55f88de35a3ee6e1ec2db6da9b0358e859f1
            ;;
        Linux:aarch64|Linux:arm64)
            asset=uv-aarch64-unknown-linux-musl.tar.gz
            digest=a7045ebd5c321a7682c7e4c0eb7e091ac5ce3596967323c5e408962197f34bfd
            ;;
        Darwin:x86_64)
            asset=uv-x86_64-apple-darwin.tar.gz
            digest=ed4e96c5b2c69dc1d3f0866ad5e3b659eeb6bd3e0f2dcf60b7c7d8fa39e77e72
            ;;
        Darwin:arm64)
            asset=uv-aarch64-apple-darwin.tar.gz
            digest=d905e1a64548255c3ed1235fc933e5f7d0d5b7351d2b458c715d47577fe1412c
            ;;
        *) printf '%s\n' 'No uv release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" uv \
        "https://github.com/astral-sh/uv/releases/download/0.13.12/$asset" "$digest" "$directory/uv" "$directory/uvx"
)
