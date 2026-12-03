#!/bin/sh
set -eu

. "$(dirname "$0")/../src/shly.sh"

fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

install_probe() {
    mkdir "$1/bin" || return 1
    printf '%s\n' "$1" > "$1/prefix" || return 1
    printf '%s\n' "$2" > "$1/version" || return 1
    cat > "$1/bin/shly-test-probe" <<'EOF' || return 1
#!/bin/sh
cat "$(dirname "$0")/../version" || exit 1
printf '%s\n' "$@"
EOF
    chmod +x "$1/bin/shly-test-probe"
}

fail_install() {
    printf '%s\n' partial > "$1/partial"
    return 23
}

SHLY_STORE_DIR="$fixture/store with spaces"
first=$(shly_store_install probe@1 install_probe first)
second=$(shly_store_install probe@2 install_probe second)
[ "$first" != "$second" ]
[ "$first" = "$SHLY_STORE_DIR/packages/probe@1" ]
[ -d "$(cat "$first/prefix")" ]
[ "$(shly_store_install probe@1 false)" = "$first" ]
[ "$(cat "$first/version")" = first ]

shly_env_define first probe@1
shly_env_define second probe@2
shly_env_define ordered probe@2 probe@1
[ "$(shly_env_run first shly-test-probe 'an argument')" = 'first
an argument' ]
[ "$(shly_env_run second shly-test-probe selected)" = 'second
selected' ]
[ "$(shly_env_run ordered shly-test-probe selected)" = 'second
selected' ]
shly_env_run first sh -ec 'test "$(shly-test-probe nested)" = "first
nested"'

if shly_env_define first missing@1 2>/dev/null; then
    printf '%s\n' 'An environment accepted a missing package' >&2
    exit 1
fi
[ "$(shly_env_run first shly-test-probe preserved)" = 'first
preserved' ]
shly_env_define first probe@2
[ "$(shly_env_run first shly-test-probe updated)" = 'second
updated' ]

caller_path=$PATH
shly_env_define empty
shly_env_run empty sh -ec 'test "$PATH" = "$1"' sh "$caller_path"
status=0
shly_env_run first sh -c 'exit 7' || status=$?
[ "$status" -eq 7 ]
[ "$PATH" = "$caller_path" ]

configuration="$fixture/project environment"
cat > "$configuration" <<'EOF'
shly_project_environment() {
    case $1 in
        first) shly_env_package probe@3 install_probe project ;;
        other) shly_env_package probe@4 install_probe other ;;
        broken) shly_env_package broken@1 fail_install ;;
        *) return 1 ;;
    esac
}
EOF

[ "$(shly_env_file_path "$configuration" first)" = "$SHLY_STORE_DIR/packages/probe@3/bin" ]
[ "$(shly_env_run_file "$configuration" first shly-test-probe selected)" = 'project
selected' ]
[ ! -L "$SHLY_STORE_DIR/packages/probe@4" ]
[ "$(shly_env_run_file "$configuration" other shly-test-probe selected)" = 'other
selected' ]
[ "$(shly_env_run first shly-test-probe preserved)" = 'second
preserved' ]
status=0
shly_env_run_file "$configuration" broken touch "$fixture/ran" || status=$?
[ "$status" -eq 23 ]
[ ! -e "$fixture/ran" ]

status=0
shly_store_install retry@1 fail_install || status=$?
[ "$status" -eq 23 ]
[ ! -L "$SHLY_STORE_DIR/packages/retry@1" ]
set -- "$SHLY_STORE_DIR/objects/retry@1/"*
[ ! -e "$1" ]
retried=$(shly_store_install retry@1 install_probe retried)
[ ! -e "$retried/partial" ]

status=0
shly_store_install '../outside@1' install_probe rejected 2>/dev/null || status=$?
[ "$status" -eq 2 ]
mkdir -m 755 "$fixture/public-store"
if SHLY_STORE_DIR=$fixture/public-store shly_store_install probe@1 install_probe rejected 2>/dev/null; then
    printf '%s\n' 'An installation accepted a public store' >&2
    exit 1
fi
[ ! -e "$fixture/public-store/packages" ]

(
    unset SHLY_STORE_DIR
    HOME=$fixture/home
    mkdir "$HOME"
    [ "$(shly_store_install probe@1 install_probe default)" = "$HOME/.shly/packages/probe@1" ]
)

printf '%s\n' 'Store and environment tests passed'
