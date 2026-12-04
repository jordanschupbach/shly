shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=yq_linux_amd64
            digest=129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973
            ;;
        Linux:aarch64|Linux:arm64)
            asset=yq_linux_arm64
            digest=89f69310b61b68d1245065a1241d1fc843f7a36cd6103ffd77ad987613bd1b67
            ;;
        Darwin:x86_64)
            asset=yq_darwin_amd64
            digest=96d5105ffd693d6845c54fbd825b2d1bbdb8619e0a2ce6af95e5654e841e0984
            ;;
        Darwin:arm64)
            asset=yq_darwin_arm64
            digest=a2aebb93b5bdcb61bb76f630e42a0ef6a3ee10842a6516cd7b9e4080786ec593
            ;;
        *) printf '%s\n' 'No yq release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" yq \
        "https://github.com/mikefarah/yq/releases/download/v4.54.3/$asset" "$digest"
)
