shly_recipe_dependencies() {
    case $(uname -s):$(uname -m) in
        Linux:x86_64|Linux:aarch64|Linux:arm64|Darwin:x86_64|Darwin:arm64)
            printf '%s\n' cmake@4.5.0+shly.1 make@4.4.1+shly.1
            ;;
        *) printf '%s\n' 'This Clang recipe supports x86-64 and arm64 Linux and macOS.' >&2; return 1 ;;
    esac
}

shly_build_clang() (
    destination=$1
    work=$2
    jobs=$3
    shly__extract_archive \
        'https://github.com/llvm/llvm-project/releases/download/llvmorg-21.1.8/llvm-project-21.1.8.src.tar.xz' \
        '4633a23617fa31a3ea51242586ea7fb1da7140e426bd62fc164261fe036aa142' \
        "$work" || exit 1

    cmake -S "$work/llvm-project-21.1.8.src/llvm" -B "$work/build" -G 'Unix Makefiles' \
        "-DCMAKE_MAKE_PROGRAM=$(command -v make)" "-DCMAKE_INSTALL_PREFIX=$destination" \
        -DCMAKE_BUILD_TYPE=Release -DLLVM_ENABLE_PROJECTS=clang -DLLVM_TARGETS_TO_BUILD=host \
        -DLLVM_INCLUDE_TESTS=OFF -DCLANG_INCLUDE_TESTS=OFF -DLLVM_INCLUDE_EXAMPLES=OFF \
        -DLLVM_INCLUDE_BENCHMARKS=OFF -DLLVM_ENABLE_ZLIB=OFF -DLLVM_ENABLE_ZSTD=OFF \
        -DLLVM_ENABLE_LIBXML2=OFF &&
        cmake --build "$work/build" --parallel "$jobs" && cmake --install "$work/build"
)

shly_recipe_install() {
    shly__install_built_tool "$1" clang shly_build_clang clang++
}
