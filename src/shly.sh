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

# Download a checksum-pinned HTTPS file.
# Usage: shly__download_verified URL DIGEST FILE
# DIGEST is a SHA-256 hash or sha512:HASH.
shly__download_verified() (
    url=$1
    digest=$2
    download=$3

    if ! shly_has_executable curl; then
        printf '%s\n' 'Downloading a release requires curl.' >&2
        exit 1
    fi
    bits=256
    case $digest in sha512:*) bits=512; digest=${digest#sha512:} ;; esac
    checksum_tool=sha${bits}sum
    if ! shly_has_executable "$checksum_tool" && ! shly_has_executable shasum; then
        printf 'Verifying a download requires %s or shasum.\n' "$checksum_tool" >&2
        exit 1
    fi

    command curl --proto '=https' --proto-redir '=https' -fsSL -o "$download" "$url" || exit 1
    if shly_has_executable "$checksum_tool"; then
        checksum=$(command "$checksum_tool" < "$download") || exit 1
    else
        checksum=$(command shasum -a "$bits" < "$download") || exit 1
    fi
    if [ "${checksum%% *}" != "$digest" ]; then
        printf 'SHA-%s verification failed for %s\n' "$bits" "${url##*/}" >&2
        exit 1
    fi
)

# Extract selected members from a checksum-pinned HTTPS archive.
# Usage: shly__extract_archive URL DIGEST DIRECTORY [MEMBER...]
shly__extract_archive() (
    url=$1
    digest=$2
    directory=$3
    shift 3
    archive=${url##*/}
    download=$directory/$archive
    case $archive in *.zip) extractor=unzip ;; *) extractor=tar ;; esac
    if ! shly_has_executable "$extractor"; then
        printf 'Extracting %s requires %s.\n' "$archive" "$extractor" >&2
        exit 1
    fi
    shly__download_verified "$url" "$digest" "$download" || exit "$?"
    case $extractor in
        unzip) command unzip -q "$download" "$@" -d "$directory" || exit 1 ;;
        tar) command tar -xf "$download" -C "$directory" "$@" || exit 1 ;;
    esac
    rm "$download"
)

# Install a standalone release executable, or selected executables from an archive.
# The first member becomes PROGRAM. Additional members keep their names.
# Usage: shly__install_release_tool PREFIX PROGRAM URL DIGEST [MEMBER...]
shly__install_release_tool() (
    bin=$1/bin
    program=$2
    url=$3
    digest=$4
    shift 4
    mkdir -p "$bin" || exit 1
    stage=$(shly__work_dir "$bin") || exit 1
    trap 'rm -rf "$stage"' 0
    trap 'exit 1' HUP INT TERM

    if [ "$#" -eq 0 ]; then
        shly__download_verified "$url" "$digest" "$stage/$program" || exit "$?"
    else
        mkdir "$stage/archive" && shly__extract_archive "$url" "$digest" "$stage/archive" "$@" || exit "$?"
        mv "$stage/archive/$1" "$stage/$program" || exit 1
        shift
        for member do
            mv "$stage/archive/$member" "$stage/${member##*/}" || exit 1
            chmod 755 "$stage/${member##*/}" || exit 1
        done
    fi
    chmod 755 "$stage/$program" || exit 1
    if ! ln "$stage/$program" "$bin" 2>/dev/null; then
        shly_has_executable "$bin/$program"
        exit "$?"
    fi
    for member do
        ln "$stage/${member##*/}" "$bin" 2>/dev/null || :
    done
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

# Build into a permanent private directory, then publish the tested compiler.
# BUILDER receives the install directory, the scratch directory and job count.
shly__install_built_tool() (
    prefix=$1
    program=$2
    builder=$3
    shift 3
    jobs=${SHLY_BUILD_JOBS:-2}
    case $jobs in ''|*[!0-9]*) jobs=0 ;; esac
    if ! [ "$jobs" -gt 0 ] 2>/dev/null; then
        printf '%s\n' 'SHLY_BUILD_JOBS must be a positive integer.' >&2
        exit 2
    fi
    mkdir -p "$prefix/bin" "$prefix/lib/shly" || exit 1
    artifact=$(shly__work_dir "$prefix/lib/shly") || exit 1
    work=
    published=0
    trap '[ -z "$work" ] || rm -rf "$work"; [ "$published" -eq 1 ] || rm -rf "$artifact"' 0
    trap 'exit 1' HUP INT TERM
    work=$(shly__work_dir "${TMPDIR:-/tmp}") || exit 1

    ( "$builder" "$artifact" "$work" "$jobs" ) >&2 || exit "$?"
    "$artifact/bin/$program" --version >/dev/null || exit 1
    if [ "${shly__public_install-}" = 1 ]; then
        chmod 755 "$artifact" || exit 1
    fi
    published=1
    if ! ln -s "$artifact/bin/$program" "$prefix/bin" 2>/dev/null; then
        published=0
        shly_has_executable "$prefix/bin/$program"
        exit "$?"
    fi
    for tool do
        if shly_has_executable "$artifact/bin/$tool"; then
            ln -s "$artifact/bin/$tool" "$prefix/bin" 2>/dev/null || :
        fi
    done
)

shly__recipe_file() (
    repository=${SHLY_RECIPE_SOURCE:-https://raw.githubusercontent.com/jordanschupbach/shly/main/recipes}
    case $repository in
        https://*)
            if ! shly_has_executable curl; then
                printf '%s\n' 'Fetching shly recipes over HTTPS requires curl.' >&2
                exit 1
            fi
            command curl -q --proto '=https' --proto-redir '=https' -fsSL "${repository%/}/$1"
            ;;
        /*) cat "${repository%/}/$1" ;;
        *) printf '%s\n' 'Set SHLY_RECIPE_SOURCE to an HTTPS URL or an absolute recipe directory.' >&2; exit 2 ;;
    esac
)

# Print the package ID selected by the recipe repository for NAME.
# Usage: shly_recipe_id NAME
shly_recipe_id() (
    if [ "$#" -ne 1 ] || ! shly__valid_label "$1"; then
        printf '%s\n' 'Usage: shly_recipe_id NAME' >&2
        exit 2
    fi
    version=$(shly__recipe_file "$1/version") || {
        printf 'Cannot read the current recipe version for %s.\n' "$1" >&2
        exit 1
    }
    if ! shly__valid_label "$version"; then
        printf 'Invalid recipe version for %s.\n' "$1" >&2
        exit 1
    fi
    printf '%s@%s\n' "$1" "$version"
)

# Install a versioned recipe under PREFIX. The recipe defines shly_recipe_install PREFIX.
# Usage: shly_install_recipe PREFIX NAME@VERSION
shly_install_recipe() (
    if [ "$#" -ne 2 ] || [ -z "$1" ] || ! shly__valid_package_id "$2"; then
        printf '%s\n' 'Usage: shly_install_recipe PREFIX NAME@VERSION' >&2
        exit 2
    fi
    case $1 in
        /*) prefix=$1 ;;
        *) prefix=$PWD/$1 ;;
    esac
    package_id=$2
    case " ${shly__recipe_chain-} " in
        *" $package_id "*)
            printf 'Cyclic recipe dependency: %s %s\n' "$shly__recipe_chain" "$package_id" >&2
            exit 1
            ;;
    esac
    shly__recipe_chain=${shly__recipe_chain:+$shly__recipe_chain }$package_id
    program=${package_id%%@*}
    executable=$prefix/bin/$program
    if shly_has_executable "$executable"; then
        exit 0
    fi
    if [ -e "$executable" ] || [ -L "$executable" ]; then
        printf 'Cannot install over %s\n' "$executable" >&2
        exit 1
    fi

    recipe_dir=$(shly__work_dir "${TMPDIR:-/tmp}") || exit 1
    trap 'rm -rf "$recipe_dir"' 0
    trap 'exit 1' HUP INT TERM
    recipe=$recipe_dir/recipe.sh
    if ! shly__recipe_file "$program/${package_id#*@}.sh" > "$recipe"; then
        printf 'Cannot fetch recipe %s.\n' "$package_id" >&2
        exit 1
    fi
    sh -n "$recipe" || exit 1
    (
        shly_recipe_install() {
            printf 'Recipe %s must define shly_recipe_install.\n' "$package_id" >&2
            return 1
        }
        shly_recipe_dependencies() { :; }
        # shellcheck source=/dev/null
        . "$recipe" || exit "$?"
        ( shly_recipe_dependencies ) > "$recipe_dir/dependencies" || exit "$?"

        dependency_path=
        while IFS= read -r dependency <&3 || [ -n "$dependency" ]; do
            if ! shly__valid_package_id "$dependency"; then
                printf 'Invalid dependency %s in recipe %s. Expected NAME@VERSION.\n' "$dependency" "$package_id" >&2
                exit 1
            fi
            dependency_prefix=$(shly__public_install=0 shly_store_install \
                "$dependency" shly_install_recipe "$dependency") || {
                printf 'Cannot install dependency %s for %s.\n' "$dependency" "$package_id" >&2
                exit 1
            }
            dependency_path=${dependency_path:+$dependency_path:}$dependency_prefix/bin
        done 3< "$recipe_dir/dependencies"
        if [ -n "$dependency_path" ]; then
            PATH=$dependency_path${PATH+:$PATH}
            export PATH
        fi
        shly_recipe_install "$prefix"
    ) || exit "$?"
    if ! shly_has_executable "$executable"; then
        printf 'Recipe %s did not install %s.\n' "$package_id" "$executable" >&2
        exit 1
    fi
)

# Preserve the installer callbacks used by existing scripts and environments.
shly_install_cmake() {
    [ "$#" -eq 1 ] || return 2
    shly_install_recipe "$1" cmake@4.5.0+shly.1
}

shly_install_make() {
    [ "$#" -eq 1 ] || return 2
    shly_install_recipe "$1" make@4.4.1+shly.1
}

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
