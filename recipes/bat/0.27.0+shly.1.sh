shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=bat-v0.27.0-x86_64-unknown-linux-musl.tar.gz
            digest=350b244087c555d316f82c3c2ee45e3273b4dac2530890be892452eb8aa3d22c
            ;;
        Linux:aarch64|Linux:arm64)
            asset=bat-v0.27.0-aarch64-unknown-linux-musl.tar.gz
            digest=4a071fc6bcf3cd6eca70981b172cf0f0e25ba8caa286daddaf4303576172f9bd
            ;;
        Darwin:x86_64)
            asset=bat-v0.27.0-x86_64-apple-darwin.tar.gz
            digest=29029a4aaecef1ec873aa319047bf70803026bd3eaff664011fff650f73355f9
            ;;
        Darwin:arm64)
            asset=bat-v0.27.0-aarch64-apple-darwin.tar.gz
            digest=3bd50d70e1a2c52c57b4ffaaee3113595ec970604bf1b4e2e0992e3e1752c23b
            ;;
        *) printf '%s\n' 'No bat release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" bat \
        "https://github.com/sharkdp/bat/releases/download/v0.27.0/$asset" "$digest" "$directory/bat"
)
