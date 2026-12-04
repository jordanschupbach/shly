#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
SHLY_RECIPE_SOURCE=$repo/recipes

fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/bin" "$fixture/package" "$fixture/package/bin" "$fixture/source"
for utility in cat mkdir ln rm sh uname; do
    ln -s "$(command -v "$utility")" "$fixture/bin/$utility"
done
touch "$fixture/source/CMakeLists.txt"

shly__extract_archive() (
    printf '%s\n' download >> "$fixture/log" || return 1
    [ "${SHLY_TEST_FAIL_DOWNLOAD-}" != 1 ] || return 1
    archive=${1##*/}
    directory=$3/${archive%.tar.gz}
    case $archive in *macos*) directory=$directory/CMake.app/Contents ;; esac
    mkdir -p "$directory/bin" && ln -s "$fixture/package/bin/cmake" "$directory/bin/cmake"
)

cat > "$fixture/package/bin/cmake" <<'EOF'
#!/bin/sh
set -eu
case $1 in
    --version) printf '%s\n' 'cmake version 4.5.0' ;;
    -S)
        [ -f "$2/CMakeLists.txt" ] && [ "$3" = -B ] || exit 1
        [ "$5" = '-DCMAKE_BUILD_TYPE=Release' ] || exit 1
        mkdir "$4"
        : > "$4/configured"
        ;;
    --build)
        [ -f "$2/configured" ] || exit 1
        : > "$2/built"
        ;;
    --install)
        [ -f "$2/built" ] && [ "$3" = --prefix ] || exit 1
        : > "$4/bin/example-project"
        ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$fixture/package/bin/cmake"

(
    PATH=$fixture/bin
    export PATH

    prefix="$fixture/install prefix"
    if shly_has_executable cmake; then
        printf '%s\n' 'Expected cmake to be absent from PATH' >&2
        exit 1
    fi
    shly_install_cmake_project "$fixture/source" "$prefix" -DCMAKE_BUILD_TYPE=Release
    [ -f "$prefix/bin/example-project" ]
    shly_has_executable "$prefix/bin/cmake"
    shly_install_cmake "$prefix"

    # The install should be reused, with just one download in the log.
    {
        IFS= read -r first
        [ "$first" = download ]
        if IFS= read -r extra; then
            printf '%s\n' 'CMake was installed more than once' >&2
            exit 1
        fi
    } < "$fixture/log"

    retry_prefix=$fixture/retry
    if SHLY_TEST_FAIL_DOWNLOAD=1 shly_install_cmake "$retry_prefix"; then
        printf '%s\n' 'Expected a failed download to fail the installation' >&2
        exit 1
    fi
    [ ! -L "$retry_prefix/bin/cmake" ]
    set -- "$retry_prefix/lib/shly/"*
    [ ! -e "$1" ]
    shly_install_cmake "$retry_prefix"
    shly_has_executable "$retry_prefix/bin/cmake"
)

printf '%s\n' 'CMake installation tests passed'
