shly_recipe_dependencies() {
    case $(uname -s):$(uname -m) in
        Linux:x86_64|Linux:aarch64|Linux:arm64|Darwin:x86_64|Darwin:arm64)
            printf '%s\n' cmake@4.5.0+shly.1 make@4.4.1+shly.1
            ;;
        *) printf '%s\n' 'This Ninja recipe supports x86-64 and arm64 Linux and macOS.' >&2; return 1 ;;
    esac
}

shly_build_ninja() (
    destination=$1
    work=$2
    jobs=$3
    shly__extract_archive \
        'https://github.com/ninja-build/ninja/archive/refs/tags/v1.13.2.tar.gz' \
        '974d6b2f4eeefa25625d34da3cb36bdcebe7fbce40f4c16ac0835fd1c0cbae17' \
        "$work" || exit 1

    cmake -S "$work/ninja-1.13.2" -B "$work/build" -G 'Unix Makefiles' \
        "-DCMAKE_MAKE_PROGRAM=$(command -v make)" "-DCMAKE_INSTALL_PREFIX=$destination" \
        -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF &&
        cmake --build "$work/build" --parallel "$jobs" && cmake --install "$work/build"
)

shly_recipe_install() {
    shly__install_built_tool "$1" ninja shly_build_ninja
}
