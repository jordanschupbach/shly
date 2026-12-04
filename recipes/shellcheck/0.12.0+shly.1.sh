shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=shellcheck-v0.12.0.linux.x86_64.tar.gz
            digest=11b3672390576d2dc9d7172d52d51a90f917100b07e0f840a1a96bcc6bc9294e
            ;;
        Linux:aarch64|Linux:arm64)
            asset=shellcheck-v0.12.0.linux.aarch64.tar.gz
            digest=67c620344c90f87fe229844d537bc45499c9e6bb93efeb136d0ccf05b6f51aed
            ;;
        Darwin:x86_64)
            asset=shellcheck-v0.12.0.darwin.x86_64.tar.gz
            digest=5d7d970bb3b1f4bbc085bb832931732628969873df9e13678cd0204ab540fc65
            ;;
        Darwin:arm64)
            asset=shellcheck-v0.12.0.darwin.aarch64.tar.gz
            digest=c014f7e5f766d68c9ce6f2cd322f8c2b7e531dc7ad7f008b30ec76b6d606a307
            ;;
        *) printf '%s\n' 'No shellcheck release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" shellcheck \
        "https://github.com/koalaman/shellcheck/releases/download/v0.12.0/$asset" "$digest" shellcheck-v0.12.0/shellcheck
)
