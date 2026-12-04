shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=dufs-v0.47.0-x86_64-unknown-linux-musl.tar.gz
            digest=c715c44b195f6133ca0f47e6fdc8d6015ec64b7fd9ac8e1c578ca23a92206aa4
            ;;
        Linux:aarch64|Linux:arm64)
            asset=dufs-v0.47.0-aarch64-unknown-linux-musl.tar.gz
            digest=faf1c961ad47c5d636b14956b6279e1278453517cd5d3c274d21d522b495800a
            ;;
        Darwin:x86_64)
            asset=dufs-v0.47.0-x86_64-apple-darwin.tar.gz
            digest=f7df8da364ea46aefbc456855ac44bbfbbd05972ab99f966d09e2b4541d55039
            ;;
        Darwin:arm64)
            asset=dufs-v0.47.0-aarch64-apple-darwin.tar.gz
            digest=8a9dd5f67f1d32e5808ca3cf1b5499322cd48d2cc82562b1984b49ebaef331ee
            ;;
        *) printf '%s\n' 'No dufs release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" dufs \
        "https://github.com/sigoden/dufs/releases/download/v0.47.0/$asset" "$digest" dufs
)
