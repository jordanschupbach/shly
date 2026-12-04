shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=fzf-0.75.0-linux_amd64.tar.gz
            digest=0d6640f83582d991cf429754baad64b07e3a4e439a6019670f4b91da1314141c
            ;;
        Linux:aarch64|Linux:arm64)
            asset=fzf-0.75.0-linux_arm64.tar.gz
            digest=bd0717badb6a5620387e014bb94209aac4d9eab6ab77b5348eabb0833aeb4d59
            ;;
        Darwin:x86_64)
            asset=fzf-0.75.0-darwin_amd64.tar.gz
            digest=8fa67fa874468b8e73ecad2df82cc110026f45d10605128aaac6b191262d2844
            ;;
        Darwin:arm64)
            asset=fzf-0.75.0-darwin_arm64.tar.gz
            digest=1e76698eb481436e42119bea6aa6e2bd9552ff090789d769c286e3c3a4e0ded6
            ;;
        *) printf '%s\n' 'No fzf release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" fzf \
        "https://github.com/junegunn/fzf/releases/download/v0.75.0/$asset" "$digest" fzf
)
