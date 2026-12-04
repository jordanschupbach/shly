shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=ripgrep-16.0.0-x86_64-unknown-linux-musl.tar.gz
            digest=54268ab4643c00a290a29b0086066d64b3f56236dd805ec64629a86f9bd29fd0
            ;;
        Linux:aarch64|Linux:arm64)
            asset=ripgrep-16.0.0-aarch64-unknown-linux-musl.tar.gz
            digest=374f1886be881e8e8683d7107278f7af1b6017fda75eb97de71f5783f42b0110
            ;;
        Darwin:x86_64)
            asset=ripgrep-16.0.0-x86_64-apple-darwin.tar.gz
            digest=aa9183b0e0bfac03c5818895ad18b75001c402d230063898abfe5a58cd413caa
            ;;
        Darwin:arm64)
            asset=ripgrep-16.0.0-aarch64-apple-darwin.tar.gz
            digest=5a145656d5067144001bfce6648767fd3254599aa736f1ffdb7fb907760b8ca1
            ;;
        *) printf '%s\n' 'No ripgrep release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" ripgrep \
        "https://github.com/BurntSushi/ripgrep/releases/download/16.0.0/$asset" "$digest" "$directory/rg" || exit $?
    if [ ! -e "$1/bin/rg" ] && [ ! -L "$1/bin/rg" ]; then
        ln -s ripgrep "$1/bin/rg"
    fi
)
