shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=chezmoi_2.74.2_linux-musl_amd64.tar.gz
            digest=0570eea5af5dea146d872423a65bdf46f140087fbb01ed279dc0c219e1e1da49
            ;;
        Linux:aarch64|Linux:arm64)
            asset=chezmoi_2.74.2_linux_arm64.tar.gz
            digest=bb1521dd02aff3967d61937213110e79ddd6e181e0856cf51e80dba01fda245f
            ;;
        Darwin:x86_64)
            asset=chezmoi_2.74.2_darwin_amd64.tar.gz
            digest=26c75a1519bde46306a0d4232dcba3223c76683c0162b70438fc2775702dda05
            ;;
        Darwin:arm64)
            asset=chezmoi_2.74.2_darwin_arm64.tar.gz
            digest=fa14debabd557a9bb88a35c2950be6f5a8adf12e1c8cc26a9e0ee62fe0bdef2b
            ;;
        *) printf '%s\n' 'No chezmoi release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" chezmoi \
        "https://github.com/twpayne/chezmoi/releases/download/v2.74.2/$asset" "$digest" chezmoi
)
