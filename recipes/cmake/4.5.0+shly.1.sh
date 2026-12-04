# Download and verify one of Kitware's CMake 4.5.0 binary archives.
shly__download_cmake() (
    directory=$1
    version=4.5.0
    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            platform=linux-x86_64
            digest=81f0d5b0960fb6adc8197030ffc827fba937640d51e73e39e0e9e40d88c66f6f
            ;;
        Linux:aarch64|Linux:arm64)
            platform=linux-aarch64
            digest=0c8447e7bba9701467b5ac6155d157aa9e309e71af4981f78bd4b9176107f553
            ;;
        Darwin:x86_64|Darwin:arm64)
            platform=macos-universal
            digest=a645d69fd21e521759cc0c64e7c60462d43faf0c7214ac05f75c80f7c5037dde
            ;;
        *)
            printf '%s\n' 'No bundled CMake download is available for this platform.' >&2
            exit 1
            ;;
    esac

    archive=cmake-$version-$platform
    shly__extract_archive "https://cmake.org/files/v${version%.*}/$archive.tar.gz" \
        "$digest" "$directory" || exit 1

    case $platform in
        macos-universal) printf '%s\n' "$directory/$archive/CMake.app/Contents/bin/cmake" ;;
        *) printf '%s\n' "$directory/$archive/bin/cmake" ;;
    esac
)

# Keep CMake's own tool paths executable on Linux systems without the standard
# ELF interpreter path. Resolve the host's glibc again after system upgrades.
shly__wrap_cmake_tools() (
    bin_directory=$1
    runtime=$bin_directory/.shly-glibc
    cat > "$runtime" <<'EOF' || exit 1
#!/bin/sh
dependencies=$(ldd /bin/sh 2>/dev/null) || exit 1
libc=$(printf '%s\n' "$dependencies" | awk '$1 == "libc.so.6" && $2 == "=>" {print $3; exit}')
case $libc in
    /*/libc.so.6) library_path=${libc%/*} ;;
    *) exit 1 ;;
esac
for loader in "$library_path"/ld-linux*.so.*; do
    if [ -x "$loader" ]; then
        exec "$loader" --library-path "$library_path" "$@"
    fi
done
exit 1
EOF
    chmod +x "$runtime" || exit 1
    for tool in cmake ccmake cpack ctest; do
        executable=$bin_directory/$tool
        if shly_has_executable "$executable"; then
            mv "$executable" "$executable.real" &&
                shly__write_launcher "$executable" '' "$runtime" "$executable.real" || exit 1
        fi
    done
)

shly_recipe_install() (
    prefix=$1

    mkdir -p "$prefix/bin" "$prefix/lib/shly" || exit 1
    directory=$(shly__work_dir "$prefix/lib/shly") || exit 1
    published=0
    trap '[ "$published" -eq 1 ] || rm -rf "$directory"' 0
    trap 'exit 1' HUP INT TERM

    executable=$(shly__download_cmake "$directory") || exit 1
    if ! shly_has_executable "$executable"; then
        printf '%s\n' 'The CMake archive did not contain an executable.' >&2
        exit 1
    fi
    bin_directory=${executable%/*}
    if ! "$executable" --version >/dev/null 2>&1; then
        if [ "$(uname -s)" != Linux ] || ! shly__wrap_cmake_tools "$bin_directory" ||
            ! "$executable" --version >/dev/null; then
            printf '%s\n' 'The downloaded CMake executable could not run on this system.' >&2
            exit 1
        fi
    fi
    if [ "${shly__public_install-}" = 1 ]; then
        chmod 755 "$directory" || exit 1
    fi

    # Publish only after CMake runs. Another installer may win this race.
    published=1
    if ! ln -s "$executable" "$prefix/bin" 2>/dev/null; then
        published=0
        if shly_has_executable "$prefix/bin/cmake"; then
            exit 0
        fi
        printf 'Could not link CMake into %s/bin\n' "$prefix" >&2
        exit 1
    fi
    for tool in ccmake cpack ctest; do
        if shly_has_executable "$bin_directory/$tool"; then
            ln -s "$bin_directory/$tool" "$prefix/bin" 2>/dev/null || :
        fi
    done
)
