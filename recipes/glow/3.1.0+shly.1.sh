shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=glow_3.1.0_Linux_x86_64.tar.gz
            digest=cd7d25a9dda31e658b543b22628838f84fb4752d531ddbef882c3ef8133096d7
            ;;
        Linux:aarch64|Linux:arm64)
            asset=glow_3.1.0_Linux_arm64.tar.gz
            digest=909b02376eafd60480e19b2549aded0ee7e5533c438aa0bdabafcb144bc16991
            ;;
        Darwin:x86_64)
            asset=glow_3.1.0_Darwin_x86_64.tar.gz
            digest=a4e47dc3b017558d9da5b6c74908e6ccb535c13d979feaca1bfc93a1cccdde78
            ;;
        Darwin:arm64)
            asset=glow_3.1.0_Darwin_arm64.tar.gz
            digest=83b9436168493e5bf11b544f17282c1dee7ae68a0048e0d684813395145c9080
            ;;
        *) printf '%s\n' 'No glow release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" glow \
        "https://github.com/charmbracelet/glow/releases/download/v3.1.0/$asset" "$digest" "$directory/glow"
)
