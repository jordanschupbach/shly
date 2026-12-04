# Check for an executable file on PATH. An argument containing a slash is
# checked directly as a file path.
# Usage: shly_has_executable NAME_OR_PATH
# Returns 0 if found, 1 if unavailable, or 2 for invalid arguments.
shly_has_executable() {
    shly__find_executable "$@" >/dev/null
}

shly__find_executable() (
    [ "$#" -eq 1 ] || return 2
    case $1 in
        ''|-*) return 2 ;;
        */*) [ -f "$1" ] && [ -x "$1" ] && printf '%s\n' "$1"; return $? ;;
    esac

    [ "${PATH+x}" ] || return 1
    remaining_path=$PATH
    while :; do
        directory=${remaining_path%%:*}
        candidate=${directory:-.}/$1
        if [ -f "$candidate" ] && [ -x "$candidate" ]; then
            printf '%s\n' "$candidate"
            return "$?"
        fi

        case $remaining_path in
            *:*) remaining_path=${remaining_path#*:} ;;
            *) return 1 ;;
        esac
    done
)

# Create a private working directory using POSIX mkdir. The caller owns cleanup.
shly__work_dir() (
    parent=$1
    case $parent in
        /*) ;;
        *) parent=$PWD/$parent ;;
    esac
    attempt=0
    while [ "$attempt" -lt 100 ]; do
        directory=$parent/shly.$$.$attempt
        if mkdir -m 700 "$directory" 2>/dev/null; then
            printf '%s\n' "$directory"
            exit 0
        fi
        if [ ! -e "$directory" ] && [ ! -L "$directory" ]; then
            break
        fi
        attempt=$((attempt + 1))
    done
    printf 'shly could not create a working directory under %s\n' "$parent" >&2
    exit 1
)

shly__valid_label() {
    case $1 in
        ''|[!a-z0-9]*|*[!a-z0-9._+-]*) return 1 ;;
    esac
}

shly__valid_package_id() {
    case $1 in
        *@*) shly__valid_label "${1%%@*}" && shly__valid_label "${1#*@}" ;;
        *) return 1 ;;
    esac
}

shly__store_root() (
    store=${SHLY_STORE_DIR:-${HOME:+$HOME/.shly}}
    while [ "${store%/}" != "$store" ]; do
        store=${store%/}
    done
    case $store in
        *:*|*'
'*) printf '%s\n' 'The shly store path cannot contain a colon or newline.' >&2; exit 2 ;;
        /*) ;;
        *) printf '%s\n' 'Set HOME or set SHLY_STORE_DIR to an absolute store path.' >&2; exit 2 ;;
    esac
    if [ "${1-}" = create ]; then
        umask 077
        mkdir -p "$store" || exit 1
    fi

    owner=$(id -u) || exit 1
    if ! private=$(find "$store" -prune -type d -user "$owner" -perm 0700 -print 2>/dev/null) ||
        [ "$private" != "$store" ]; then
        printf 'The shly store must be owned by the current user with mode 0700: %s\n' "$store" >&2
        exit 1
    fi
    printf '%s\n' "$store"
)

shly__store_subdir() {
    if [ -L "$1" ]; then
        printf 'A shly store directory cannot be a symbolic link: %s\n' "$1" >&2
        return 1
    fi
    mkdir -p "$1"
}

shly__stored_package() {
    [ -L "$1" ] && [ -d "$1" ]
}

# Install a package once per ID. The installer receives PREFIX before its arguments.
# Usage: shly_store_install NAME@VERSION INSTALLER [ARGS...]
# Prints the published prefix on success. Installer output goes to stderr.
shly_store_install() (
    if [ "$#" -lt 2 ] || ! shly__valid_package_id "$1"; then
        printf '%s\n' 'Usage: shly_store_install NAME@VERSION INSTALLER [ARGS...]' >&2
        exit 2
    fi
    package_id=$1
    installer=$2
    shift 2
    umask 077
    store=$(shly__store_root create) || exit 1
    shly__store_subdir "$store/packages" && shly__store_subdir "$store/objects" || exit 1
    package=$store/packages/$package_id
    if shly__stored_package "$package"; then
        printf '%s\n' "$package"
        exit 0
    fi
    if [ -e "$package" ] || [ -L "$package" ]; then
        printf 'Cannot publish over the existing store entry: %s\n' "$package" >&2
        exit 1
    fi

    # The installer sees its permanent prefix, even when it embeds absolute paths.
    objects=$store/objects/$package_id
    shly__store_subdir "$objects" || exit 1
    directory=$(shly__work_dir "$objects") || exit 1
    prefix=$directory/$package_id
    published=0
    trap '[ "$published" -eq 1 ] || rm -rf "$directory"' 0
    trap 'exit 1' HUP INT TERM

    mkdir "$prefix" || exit 1
    ( "$installer" "$prefix" "$@" ) >&2 || exit "$?"
    if [ ! -d "$prefix" ] || [ -L "$prefix" ]; then
        printf 'Installer did not preserve its package prefix: %s\n' "$prefix" >&2
        exit 1
    fi

    published=1
    # Pass the parent directory so ln never follows an existing package link.
    if ! ln -s "$prefix" "$store/packages" 2>/dev/null; then
        published=0
        if ! shly__stored_package "$package"; then
            printf 'Could not publish store entry: %s\n' "$package" >&2
            exit 1
        fi
    fi
    printf '%s\n' "$package"
)

# Declare or replace a named environment with an ordered list of store IDs.
# Usage: shly_env_define NAME [NAME@VERSION...]
shly_env_define() (
    if [ "$#" -lt 1 ] || ! shly__valid_label "$1"; then
        printf '%s\n' 'Usage: shly_env_define NAME [NAME@VERSION...]' >&2
        exit 2
    fi
    name=$1
    shift
    umask 077
    store=$(shly__store_root create) || exit 1
    shly__store_subdir "$store/environments" || exit 1

    manifest=$store/environments/$name
    if [ -L "$manifest" ] || { [ -e "$manifest" ] && [ ! -f "$manifest" ]; }; then
        printf 'Cannot replace the existing environment entry: %s\n' "$manifest" >&2
        exit 1
    fi
    directory=$(shly__work_dir "$store") || exit 1
    trap 'rm -rf "$directory"' 0
    trap 'exit 1' HUP INT TERM
    for package_id do
        if ! shly__valid_package_id "$package_id"; then
            printf 'Invalid package ID: %s\n' "$package_id" >&2
            exit 2
        fi
        if ! shly__stored_package "$store/packages/$package_id"; then
            printf 'Package is absent from the shly store: %s\n' "$package_id" >&2
            exit 1
        fi
        printf '%s\n' "$package_id" || exit 1
    done > "$directory/manifest"
    mv -f "$directory/manifest" "$manifest"
)

# Read package IDs on stdin and resolve their bin directories in order.
shly__environment_bins() (
    store=$1
    name=$2
    environment_path=
    while IFS= read -r package_id || [ -n "$package_id" ]; do
        if ! shly__valid_package_id "$package_id"; then
            printf 'Invalid package ID in environment %s: %s\n' "$name" "$package_id" >&2
            exit 1
        fi
        package=$store/packages/$package_id
        if ! shly__stored_package "$package"; then
            printf 'Package is absent from environment %s: %s\n' "$name" "$package_id" >&2
            exit 1
        fi
        environment_path=${environment_path:+$environment_path:}$package/bin
    done
    printf '%s\n' "$environment_path"
)

# Run a command with a named environment prepended to PATH in declaration order.
# Usage: shly_env_run NAME COMMAND [ARGS...]
shly_env_run() (
    if [ "$#" -lt 2 ] || ! shly__valid_label "$1"; then
        printf '%s\n' 'Usage: shly_env_run NAME COMMAND [ARGS...]' >&2
        exit 2
    fi
    name=$1
    shift
    store=$(shly__store_root) || exit 1
    manifest=$store/environments/$name
    if [ ! -f "$manifest" ] || [ -L "$manifest" ]; then
        printf 'Unknown shly environment: %s\n' "$name" >&2
        exit 1
    fi

    environment_path=$(shly__environment_bins "$store" "$name" < "$manifest") || exit 1
    if [ -n "$environment_path" ]; then
        PATH=$environment_path${PATH+:$PATH}
        export PATH
    fi
    "$@"
)

# Resolve a named environment from a trusted POSIX shell file. The file defines
# shly_project_environment NAME and calls shly_env_package for each dependency.
# Usage: shly_env_file_path FILE NAME
shly_env_file_path() (
    if [ "$#" -ne 2 ] || [ -z "$1" ] || ! shly__valid_label "$2"; then
        printf '%s\n' 'Usage: shly_env_file_path FILE NAME' >&2
        exit 2
    fi
    case $1 in
        /*) configuration=$1 ;;
        *) configuration=$PWD/$1 ;;
    esac
    if [ ! -f "$configuration" ] || [ ! -r "$configuration" ]; then
        printf 'Cannot read shly environment file: %s\n' "$configuration" >&2
        exit 1
    fi
    shly__requested_environment=$2
    shly__project_names=' '
    shly__project_bins=

    shly_project_environment() {
        printf '%s\n' 'The environment file must define shly_project_environment.' >&2
        return 1
    }
    shly_env_package() {
        case $shly__project_names in
            *" ${1%%@*} "*) return 0 ;;
        esac
        shly_store_install "$@" >/dev/null || return "$?"
        printf '%s\n' "$1"
    }
    shly_project_package() {
        [ "$shly__requested_environment" = default ] || return 0
        shly__project_prefix=$(SHLY_STORE_DIR=${configuration%/*}/.shly shly_store_install "$@") || return "$?"
        shly__project_bins=${shly__project_bins:+$shly__project_bins:}$shly__project_prefix/bin
        shly__project_names="$shly__project_names${1%%@*} "
    }

    . "$configuration" >&2 || exit "$?"
    package_ids=$(shly_project_environment "$shly__requested_environment") || exit "$?"
    if [ -n "$package_ids" ]; then
        store=$(shly__store_root) || exit 1
        environment_bins=$(shly__environment_bins "$store" "$shly__requested_environment" <<EOF
$package_ids
EOF
        ) || exit "$?"
        printf '%s\n' "${shly__project_bins:+$shly__project_bins:}$environment_bins"
    elif [ -n "$shly__project_bins" ]; then
        printf '%s\n' "$shly__project_bins"
    fi
)

# Usage: shly_env_run_file FILE NAME COMMAND [ARGS...]
shly_env_run_file() (
    if [ "$#" -lt 3 ]; then
        printf '%s\n' 'Usage: shly_env_run_file FILE NAME COMMAND [ARGS...]' >&2
        exit 2
    fi
    environment_path=$(shly_env_file_path "$1" "$2") || exit "$?"
    shift 2
    if [ -n "$environment_path" ]; then
        PATH=$environment_path${PATH+:$PATH}
        export PATH
    fi
    "$@"
)

# Download a SHA-256-pinned HTTPS archive and extract it into DIRECTORY.
# Usage: shly__extract_archive URL SHA256 DIRECTORY [MEMBER...]
shly__extract_archive() (
    url=$1
    digest=$2
    directory=$3
    shift 3
    archive=${url##*/}
    download=$directory/$archive

    if ! shly_has_executable curl || ! shly_has_executable tar; then
        printf '%s\n' 'Downloading an archive requires curl and tar.' >&2
        exit 1
    fi
    if ! shly_has_executable sha256sum && ! shly_has_executable shasum; then
        printf '%s\n' 'Verifying an archive requires sha256sum or shasum.' >&2
        exit 1
    fi

    command curl --proto '=https' --proto-redir '=https' -fsSL -o "$download" "$url" || exit 1
    if shly_has_executable sha256sum; then
        checksum=$(command sha256sum < "$download") || exit 1
    else
        checksum=$(command shasum -a 256 < "$download") || exit 1
    fi
    if [ "${checksum%% *}" != "$digest" ]; then
        printf 'SHA-256 verification failed for %s\n' "$archive" >&2
        exit 1
    fi
    command tar -xzf "$download" -C "$directory" "$@" || exit 1
    rm "$download"
)

# Quote a literal path for a generated POSIX shell launcher.
shly__shell_quote() (
    escaped=$(printf '%s.\n' "$1" | sed "s/'/'\\\\''/g") || exit 1
    printf "'%s'" "${escaped%.}"
)

# Generate a script for COMMAND and its fixed arguments, with an optional bin path.
shly__write_launcher() (
    launcher=$1
    launcher_bin=$2
    shift 2
    {
        printf '#!/bin/sh\n'
        if [ -n "$launcher_bin" ]; then
            printf 'PATH='
            shly__shell_quote "$launcher_bin" || exit 1
            printf '%s\n' '${PATH+:$PATH}' 'export PATH'
        fi
        printf 'exec'
        for argument do
            printf ' '
            shly__shell_quote "$argument" || exit 1
        done
        printf ' "$@"\n'
    } > "$launcher" && chmod +x "$launcher"
)

# Install GNU Make 4.4.1 under PREFIX.
# Usage: shly_install_make PREFIX
shly_install_make() (
    if [ "$#" -ne 1 ] || [ -z "$1" ]; then
        printf '%s\n' 'Usage: shly_install_make PREFIX' >&2
        exit 2
    fi
    case $1 in
        /*) prefix=$1 ;;
        *) prefix=$PWD/$1 ;;
    esac
    if shly_has_executable "$prefix/bin/make"; then
        exit 0
    fi
    if [ -e "$prefix/bin/make" ] || [ -L "$prefix/bin/make" ]; then
        printf 'Cannot install Make over %s\n' "$prefix/bin/make" >&2
        exit 1
    fi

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

# Install CMake under PREFIX without changing the calling shell or system.
# Usage: shly_install_cmake PREFIX
shly_install_cmake() (
    if [ "$#" -ne 1 ] || [ -z "$1" ]; then
        printf '%s\n' 'Usage: shly_install_cmake PREFIX' >&2
        exit 2
    fi
    prefix=$1
    case $prefix in
        /*) ;;
        *) prefix=$PWD/$prefix ;;
    esac
    if shly_has_executable "$prefix/bin/cmake"; then
        exit 0
    fi
    if [ -e "$prefix/bin/cmake" ] || [ -L "$prefix/bin/cmake" ]; then
        printf 'Cannot install CMake over %s\n' "$prefix/bin/cmake" >&2
        exit 1
    fi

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

# Build and install a local CMake project or one cloned from Git.
# Usage: shly_install_cmake_project [--git] SOURCE PREFIX [CMAKE_OPTIONS...]
shly_install_cmake_project() (
    clone=0
    if [ "${1-}" = --git ]; then
        clone=1
        shift
    fi
    if [ "$#" -lt 2 ] || [ -z "$1" ] || [ -z "$2" ]; then
        printf '%s\n' 'Usage: shly_install_cmake_project [--git] SOURCE PREFIX [CMAKE_OPTIONS...]' >&2
        exit 2
    fi
    source=$1
    prefix=$2
    shift 2
    case $prefix in
        /*) ;;
        *) prefix=$PWD/$prefix ;;
    esac
    case $source in
        -*) [ "$clone" -eq 1 ] || source=./$source ;;
    esac

    directory=$(shly__work_dir "${TMPDIR:-/tmp}") || exit 1
    trap 'rm -rf "$directory"' 0
    trap 'exit 1' HUP INT TERM
    if [ "$clone" -eq 1 ]; then
        if ! shly_has_executable git; then
            printf '%s\n' 'Cloning a CMake project requires Git.' >&2
            exit 1
        fi
        command git clone -- "$source" "$directory/source" || exit 1
        source=$directory/source
    fi
    if [ ! -f "$source/CMakeLists.txt" ]; then
        printf 'No CMakeLists.txt in %s\n' "$source" >&2
        exit 1
    fi

    cmake=$prefix/bin/cmake
    if ! shly_has_executable "$cmake"; then
        if shly_has_executable cmake; then
            cmake=cmake
        else
            shly_install_cmake "$prefix" || exit 1
        fi
    fi
    if [ -z "${CMAKE_GENERATOR-}" ] && ! shly_has_executable make && shly_has_executable ninja; then
        CMAKE_GENERATOR=Ninja
        export CMAKE_GENERATOR
    fi
    command "$cmake" -S "$source" -B "$directory/build" "$@" \
        "-DCMAKE_INSTALL_PREFIX=$prefix" &&
        command "$cmake" --build "$directory/build" &&
        command "$cmake" --install "$directory/build" --prefix "$prefix"
)
