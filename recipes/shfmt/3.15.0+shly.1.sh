shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=shfmt_v3.15.0_linux_amd64
            digest=f2492d84c0608cccadabf7b1f94f0b669352f17c5d19ecac5f1418b6835f5e41
            ;;
        Linux:aarch64|Linux:arm64)
            asset=shfmt_v3.15.0_linux_arm64
            digest=80d76b688845a088c186a33842ab92678de473535e8c4a52a8777d0c69bd435a
            ;;
        Darwin:x86_64)
            asset=shfmt_v3.15.0_darwin_amd64
            digest=443074cbeda9421d3733e33f2600f918f92a0e3386dfd012379a7c933f06e89d
            ;;
        Darwin:arm64)
            asset=shfmt_v3.15.0_darwin_arm64
            digest=f47c095e05b61181986ae2043ff5025b6b7232ac194a75f519ab3f8e364653a9
            ;;
        *) printf '%s\n' 'No shfmt release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" shfmt \
        "https://github.com/mvdan/sh/releases/download/v3.15.0/$asset" "$digest"
)
