shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=ruff-x86_64-unknown-linux-musl.tar.gz
            digest=3c8d5a4264558df8b1587ce32409b658069b6a1ef5bfe4d279431eb1db62a183
            ;;
        Linux:aarch64|Linux:arm64)
            asset=ruff-aarch64-unknown-linux-musl.tar.gz
            digest=dc96feed20df78c9498106cd2483e710a4db8b00b13a75954b2a37bc9f61e65c
            ;;
        Darwin:x86_64)
            asset=ruff-x86_64-apple-darwin.tar.gz
            digest=5e554db9c2663e1b84911446cab0a9fd4aa6d9a14dc751a4869d2f92209dcb70
            ;;
        Darwin:arm64)
            asset=ruff-aarch64-apple-darwin.tar.gz
            digest=72a886253072cd1bb6a5978a33a5a7add848ee315a8b0f1589f164a11c26328d
            ;;
        *) printf '%s\n' 'No ruff release is available for this platform.' >&2; exit 1 ;;
    esac

    directory=${asset%.tar.*}
    shly__install_release_tool "$1" ruff \
        "https://github.com/astral-sh/ruff/releases/download/0.17.6/$asset" "$digest" "$directory/ruff"
)
