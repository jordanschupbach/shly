shly_recipe_dependencies() {
    case $(uname -s):$(uname -m) in
        Linux:x86_64|Linux:aarch64|Linux:arm64) printf '%s\n' make@4.4.1+shly.1 ;;
        *) printf '%s\n' 'This GCC recipe supports x86-64 and arm64 Linux.' >&2; return 1 ;;
    esac
}

shly_build_gcc() (
    destination=$1
    work=$2
    jobs=$3
    source=$work/gcc-15.2.0
    shly__extract_archive 'https://gcc.gnu.org/ftp/gcc/releases/gcc-15.2.0/gcc-15.2.0.tar.xz' \
        'sha512:89047a2e07bd9da265b507b516ed3635adb17491c7f4f67cf090f0bd5b3fc7f2ee6e4cc4008beef7ca884b6b71dffe2bb652b21f01a702e17b468cca2d10b2de' \
        "$work" || exit 1

    # GCC builds these libraries in-tree. Their hashes come from the verified GCC tarball.
    for archive in gmp-6.2.1.tar.bz2 mpfr-4.1.0.tar.bz2 mpc-1.2.1.tar.gz; do
        digest=$(awk -v archive="$archive" '$2 == archive { print $1; exit }' \
            "$source/contrib/prerequisites.sha512") || exit 1
        if [ -z "$digest" ]; then
            printf 'Missing GCC prerequisite checksum for %s.\n' "$archive" >&2
            exit 1
        fi
        shly__extract_archive "https://gcc.gnu.org/pub/gcc/infrastructure/$archive" \
            "sha512:$digest" "$source" &&
            mv "$source/${archive%.tar.*}" "$source/${archive%%-*}" || exit 1
    done

    # Stage under a fixed prefix so GNU make's install rules never see project paths with spaces.
    mkdir "$work/build" && cd "$work/build" &&
        "$source/configure" --prefix=/usr/local --enable-languages=c,c++ \
            --disable-bootstrap --disable-multilib --disable-nls --without-isl &&
        make -j "$jobs" && make install "DESTDIR=$work/stage" &&
        cp -RP "$work/stage/usr/local/." "$destination" &&
        printf '%s\n' 'int main() { return 0; }' |
            "$destination/bin/g++" -x c++ -c -o "$work/probe.o" -
)

shly_recipe_install() {
    shly__install_built_tool "$1" gcc shly_build_gcc g++ gcc-ar gcc-nm gcc-ranlib
}
