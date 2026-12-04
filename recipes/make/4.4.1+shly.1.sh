# Install GNU Make 4.4.1 under PREFIX.
shly_recipe_install() (
    prefix=$1

    case $(uname -s):$(uname -m) in
        Linux:x86_64)
            architecture=x86_64
            make_digest=5b66eb4c2db0b0452f1c88d19909397f09e72425d1d9769a480d6370d8a9c310
            musl_digest=359890bc7c4dc5fee7a85192de60a471c987e4664767288578beca60a44db2c8
            ;;
        Linux:aarch64|Linux:arm64)
            architecture=aarch64
            make_digest=5f9be4c947b967b060ea665907b7d0bf159baf78d6972c9e3e617f2061bbe4a7
            musl_digest=d616c430bcbe0bf452b7f6ea2669f2cad14e85644a7599f4f495115d021742ef
            ;;
        *)
            directory=$(shly__work_dir "${TMPDIR:-/tmp}") || exit 1
            trap 'rm -rf "$directory"' 0
            trap 'exit 1' HUP INT TERM
            shly__extract_archive 'https://ftp.gnu.org/gnu/make/make-4.4.1.tar.gz' \
                'dd16fb1d67bfab79a72f5e8390735c49e3e8e70b4945a15ab1f81ddb78658fb3' \
                "$directory" || exit 1
            cd "$directory/make-4.4.1" || exit 1
            # Stage the install so store paths with spaces stay out of compiler flags.
            ./configure --prefix=/usr/local --without-guile --disable-nls --disable-dependency-tracking &&
                sh ./build.sh && ./make install "DESTDIR=$directory/package" &&
                mkdir -p "$prefix" && cp -RP "$directory/package/usr/local/." "$prefix"
            exit "$?"
            ;;
    esac

    mkdir -p "$prefix/bin" "$prefix/lib/shly" || exit 1
    directory=$(shly__work_dir "$prefix/lib/shly") || exit 1
    published=0
    trap '[ "$published" -eq 1 ] || rm -rf "$directory"' 0
    trap 'exit 1' HUP INT TERM

    repository=https://dl-cdn.alpinelinux.org/alpine/v3.22/main/$architecture
    loader=lib/ld-musl-$architecture.so.1
    shly__extract_archive "$repository/make-4.4.1-r3.apk" "$make_digest" "$directory" usr/bin/make &&
        shly__extract_archive "$repository/musl-1.2.5-r13.apk" "$musl_digest" "$directory" "$loader" &&
        mkdir "$directory/bin" || exit 1
    launcher=$directory/bin/make
    # Recursive make recipes invoke MAKE through PATH, even for prefixes with spaces.
    shly__write_launcher "$launcher" "$directory/bin" "$directory/$loader" --argv0 make \
        "$directory/usr/bin/make" && "$launcher" --version >/dev/null || exit 1
    if [ "${shly__public_install-}" = 1 ]; then
        chmod 755 "$directory" || exit 1
    fi

    published=1
    if ! ln -s "$launcher" "$prefix/bin" 2>/dev/null; then
        published=0
        shly_has_executable "$prefix/bin/make" || exit 1
    fi
)
