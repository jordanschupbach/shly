shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=dust-v1.2.8-x86_64-unknown-linux-musl.tar.gz
            digest=4480bb9a3936f23cd9a1d5681618821f7f431ae47af0794be99f2baa5a88a60f
            ;;
        Linux:aarch64|Linux:arm64)
            asset=dust-v1.2.8-aarch64-unknown-linux-musl.tar.gz
            digest=02140655d64a490e1b1486ae4b55ff797c2e69666e1993cc3c42a2885e169d3c
            ;;
        Darwin:x86_64)
            asset=dust-v1.2.8-x86_64-apple-darwin.tar.gz
            digest=e875ace7b7b5aa06467375c5d297110005c48a9f16c8a38c43981f14d325372f
            ;;
        Darwin:arm64)
            asset=dust-v1.2.8-aarch64-apple-darwin.tar.gz
            digest=829b1223d968ec84b7e0f2374971f77a9b7443d99a7dfbbaa68bc374a0fe8a93
            ;;
        *) printf '%s\n' 'No dust release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" dust \
        "https://github.com/bootandy/dust/releases/download/v1.2.8/$asset" "$digest" "$directory/dust"
)
