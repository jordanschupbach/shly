shly_recipe_install() (
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            asset=task_linux_amd64.tar.gz
            digest=82ed42072d958476ee5da1619366bcc6bff06cc567eb1403e83be3b03a21dd03
            ;;
        Linux:aarch64|Linux:arm64)
            asset=task_linux_arm64.tar.gz
            digest=6dadcfe592c04b1ac4cbb3175cf4388a61e01359ce699164a2ddf441a50d36db
            ;;
        Darwin:x86_64)
            asset=task_darwin_amd64.tar.gz
            digest=c52b69cddb55a495197a70926ec39c115fbeda60c018fafa50f14f931bab7088
            ;;
        Darwin:arm64)
            asset=task_darwin_arm64.tar.gz
            digest=d6629cdfda5a490e4290e8cba9641c12fe50c7a821689462fc76a1b83ade4c82
            ;;
        *) printf '%s\n' 'No task release is available for this platform.' >&2; exit 1 ;;
    esac

    shly__install_release_tool "$1" task \
        "https://github.com/go-task/task/releases/download/v3.55.0/$asset" "$digest" task
)
