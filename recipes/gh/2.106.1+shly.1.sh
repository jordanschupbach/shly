shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=gh_2.106.1_linux_amd64.tar.gz
            digest=1bbab1a7006c882dcfb729ea48dd592958b0a681b38da26692018f941955266d
            ;;
        Linux:aarch64|Linux:arm64)
            asset=gh_2.106.1_linux_arm64.tar.gz
            digest=b661012cb007e5bb27ddc95946c1a4280d266f93af0c99cae7623b7480b72024
            ;;
        Darwin:x86_64)
            asset=gh_2.106.1_macOS_amd64.zip
            digest=58e9120d5a62718d5e9f467478e58177fe27a5764c421181742bcd10d961a5ba
            ;;
        Darwin:arm64)
            asset=gh_2.106.1_macOS_arm64.zip
            digest=629e8b6ea3d0e915091e65ef6477515c839885eba7c188383dc8773702c746d1
            ;;
        *) printf '%s\n' 'No gh release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    directory=${directory%.zip}
    shly__install_release_tool "$1" gh \
        "https://github.com/cli/cli/releases/download/v2.106.1/$asset" "$digest" "$directory/bin/gh"
)
