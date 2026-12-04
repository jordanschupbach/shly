shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=watchexec-2.8.0-x86_64-unknown-linux-musl.tar.xz
            digest=35ea667cbe4bc96c23ba2a1f46c94c46bc385b67165e3bf621c0e7e4959aa99b
            ;;
        Linux:aarch64|Linux:arm64)
            asset=watchexec-2.8.0-aarch64-unknown-linux-musl.tar.xz
            digest=3961878b21e3c1729279322f4007dd5bbf0032110fbcb5e7b983946a9ceb3bf6
            ;;
        Darwin:x86_64)
            asset=watchexec-2.8.0-x86_64-apple-darwin.tar.xz
            digest=b7f694ad19c1cf168388f3295a5e825425f7dac5cd27cffd2d89a51ed4ab0f22
            ;;
        Darwin:arm64)
            asset=watchexec-2.8.0-aarch64-apple-darwin.tar.xz
            digest=8da8bdbfb8568138616a082c05a87224e08d5cb2994feb956426291cf0c6fe10
            ;;
        *) printf '%s\n' 'No watchexec release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" watchexec \
        "https://github.com/watchexec/watchexec/releases/download/v2.8.0/$asset" "$digest" "$directory/watchexec"
)
