#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/cli" "$fixture/home" "$fixture/project with spaces" "$fixture/outside"
cp "$repo/src/shly" "$repo/src/shly.sh" "$fixture/cli/"
chmod +x "$fixture/cli/shly"
cli=$fixture/cli/shly

# Use the actual CLI, stores, and launchers with an offline CMake download.
cat >> "$fixture/cli/shly.sh" <<'EOF'

shly__download_cmake() (
    [ "${SHLY_TEST_FAIL_DOWNLOAD-}" != 1 ] || exit 23
    mkdir "$1/bin" || exit 1
    printf '%s\n' '#!/bin/sh' \
        "printf '%s\\n' '$SHLY_TEST_FLAVOR' \"\$@\"" > "$1/bin/cmake" || exit 1
    chmod +x "$1/bin/cmake" || exit 1
    printf '%s\n' "$1/bin/cmake"
)
EOF

HOME=$fixture/home
SHLY_GLOBAL_PREFIX="$fixture/global prefix"
export HOME SHLY_GLOBAL_PREFIX
unset SHLY_STORE_DIR

cd "$fixture/outside"
[ "$(SHLY_TEST_FLAVOR=global "$cli" install cmake --global)" = "$SHLY_GLOBAL_PREFIX/bin/cmake" ]
[ "$("$cli" run cmake --version)" = 'global
--version' ]
set -- "$SHLY_GLOBAL_PREFIX/lib/shly/"*
[ "$(find "$1" -prune -perm 0755 -print)" = "$1" ]

[ "$(SHLY_TEST_FLAVOR=user "$cli" install cmake --local)" = "$HOME/.local/bin/cmake" ]
PATH=$SHLY_GLOBAL_PREFIX/bin:$PATH
export PATH
[ "$("$cli" which cmake)" = "$HOME/.local/bin/cmake" ]
[ "$("$cli" run cmake 'two words')" = 'user
two words' ]

cd "$fixture/project with spaces"
cat > shly.env <<'EOF'
#!/bin/sh
shly_project_package cmake@previous false || return $? # shly-managed
install_legacy() {
    mkdir "$1/bin" && cp "$SHLY_LEGACY_PROBE" "$1/bin/legacy-probe"
}
shly_project_environment() {
    case $1 in
        default) shly_env_package cmake@legacy false && shly_env_package legacy@1 install_legacy ;;
        other) shly_env_package legacy@1 install_legacy ;;
        *) return 1 ;;
    esac
}
EOF
SHLY_LEGACY_PROBE=$fixture/legacy-probe
export SHLY_LEGACY_PROBE
printf '%s\n' '#!/bin/sh' 'printf "%s\n" legacy' > "$SHLY_LEGACY_PROBE"
chmod +x "$SHLY_LEGACY_PROBE"
cp shly.env "$fixture/original"
if SHLY_TEST_FAIL_DOWNLOAD=1 "$cli" install cmake --project; then
    printf '%s\n' 'The project install accepted a failed download.' >&2
    exit 1
fi
cmp -s shly.env "$fixture/original"

project_cmake=$(SHLY_TEST_FLAVOR=project "$cli" install cmake --project)
[ "$project_cmake" = "$PWD/.shly/packages/cmake@4.5.0+shly.1/bin/cmake" ]
[ "$("$cli" install cmake --project)" = "$project_cmake" ]
[ "$(grep -c '# shly-managed$' shly.env)" -eq 1 ]
[ "$(shly_env_run_file ./shly.env other legacy-probe)" = legacy ]
[ "$(shly_env_run_file ./shly.env default cmake --version)" = 'project
--version' ]
mkdir nested
cd nested
[ "$("$cli" which cmake)" = "$project_cmake" ]
[ "$("$cli" run cmake --version)" = 'project
--version' ]
[ "$("$cli" run legacy-probe)" = legacy ]
status=0
"$cli" run sh -c 'exit 42' || status=$?
[ "$status" -eq 42 ]

cd "$fixture/outside"
[ "$("$cli" run cmake --version)" = 'user
--version' ]

# A project installation can also initialize a directory on its own.
SHLY_TEST_FLAVOR=new-project "$cli" install cmake --project >/dev/null
[ "$("$cli" run cmake --version)" = 'new-project
--version' ]

printf '%s\n' 'Scoped CLI installation tests passed'
