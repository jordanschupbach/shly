shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=hyperfine-v2.0.0-x86_64-unknown-linux-musl.tar.gz
            digest=38e59087bd65520930a13cf513d8a493b7043741e8ad62349a8a9929eb61bc5c
            ;;
        Linux:aarch64|Linux:arm64)
            asset=hyperfine-v2.0.0-aarch64-unknown-linux-musl.tar.gz
            digest=f0591c2cb8f66f2d2624d23979cf96dc99a67cb935f9925c82b9a4e3ffe5b2e1
            ;;
        Darwin:x86_64)
            asset=hyperfine-v2.0.0-x86_64-apple-darwin.tar.gz
            digest=8afe204926afefa406ad320cef0672b739e5f676c623fbd6d43d779bacd684e3
            ;;
        Darwin:arm64)
            asset=hyperfine-v2.0.0-aarch64-apple-darwin.tar.gz
            digest=590b839cfea386b384ce0b42d16daf2910277cf30950656194bb3a5f20dea81e
            ;;
        *) printf '%s\n' 'No hyperfine release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" hyperfine \
        "https://github.com/sharkdp/hyperfine/releases/download/v2.0.0/$asset" "$digest" "$directory/hyperfine"
)
