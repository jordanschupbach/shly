#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/cli" "$fixture/home" "$fixture/project with spaces" "$fixture/outside" "$fixture/bin" "$fixture/recipes"
mkdir "$fixture/recipes/cmake" "$fixture/recipes/example-tool"
cp "$repo/src/shly" "$repo/src/shly.sh" "$fixture/cli/"
chmod +x "$fixture/cli/shly"
cli=$fixture/cli/shly

# Serve recipe files from fixtures while exercising the default HTTPS lookup.
unset SHLY_RECIPE_SOURCE
SHLY_TEST_RECIPES=$fixture/recipes
export SHLY_TEST_RECIPES
cat > "$fixture/bin/curl" <<'EOF'
#!/bin/sh
for url do :; done
case $url in
    https://raw.githubusercontent.com/jordanschupbach/shly/main/recipes/*)
        cat "$SHLY_TEST_RECIPES/${url#*/main/recipes/}"
        ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$fixture/bin/curl"
PATH=$fixture/bin:$PATH
export PATH

printf '%s\n' 4.5.0+shly.1 > "$fixture/recipes/cmake/version"
cat > "$fixture/recipes/cmake/4.5.0+shly.1.sh" <<'EOF'
shly_recipe_install() (
    [ "${SHLY_TEST_FAIL_DOWNLOAD-}" != 1 ] || exit 23
    mkdir -p "$1/bin" "$1/lib/shly/artifact" || exit 1
    printf '%s\n' '#!/bin/sh' \
        "printf '%s\\n' '$SHLY_TEST_FLAVOR' \"\$@\"" > "$1/bin/cmake" || exit 1
    chmod +x "$1/bin/cmake"
)
EOF
printf '%s\n' 1.0 > "$fixture/recipes/example-tool/version"
cat > "$fixture/recipes/example-tool/1.0.sh" <<'EOF'
shly_recipe_install() {
    mkdir -p "$1/bin" &&
        printf '%s\n' '#!/bin/sh' 'printf "%s\n" custom' > "$1/bin/example-tool" &&
        chmod +x "$1/bin/example-tool" && ln -s example-tool "$1/bin/companion"
}
EOF

HOME=$fixture/home
SHLY_GLOBAL_PREFIX="$fixture/global prefix"
export HOME SHLY_GLOBAL_PREFIX
unset SHLY_STORE_DIR

cd "$fixture/outside"
[ "$(SHLY_TEST_FLAVOR=global "$cli" install cmake --global)" = "$SHLY_GLOBAL_PREFIX/bin/cmake" ]
[ "$("$cli" run cmake --version)" = 'global
--version' ]
set -- "$SHLY_GLOBAL_PREFIX/lib/shly/installed/cmake/payload/lib/shly/"*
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
cd ..
SHLY_TEST_RECIPES=$fixture/unavailable "$cli" uninstall cmake --project
[ -x "$project_cmake" ]
if grep -q '# shly-managed$' shly.env; then exit 1; fi
grep -Fq 'shly_env_package cmake@legacy false' shly.env
[ "$(shly_env_run_file ./shly.env other legacy-probe)" = legacy ]

cd "$fixture/outside"
[ "$("$cli" run cmake --version)" = 'user
--version' ]
SHLY_RECIPE_SOURCE=$fixture/recipes "$cli" install example-tool --local >/dev/null
[ "$("$cli" run example-tool)" = custom ]
[ "$("$cli" run companion)" = custom ]
ln -s "$HOME/.local/lib/shly/installed/example-tool/payload/bin/example-tool" "$HOME/.local/bin/user-alias"
SHLY_TEST_RECIPES=$fixture/unavailable "$cli" uninstall example-tool --local
[ ! -L "$HOME/.local/bin/example-tool" ]
[ ! -L "$HOME/.local/bin/companion" ]
[ -L "$HOME/.local/bin/user-alias" ]
[ ! -e "$HOME/.local/lib/shly/installed/example-tool" ]
"$cli" install example-tool --local >/dev/null
rm "$HOME/.local/bin/companion"
cp "$SHLY_LEGACY_PROBE" "$HOME/.local/bin/companion"
"$cli" uninstall example-tool --local
[ "$("$HOME/.local/bin/companion")" = legacy ]

# A project installation can also initialize a directory on its own.
SHLY_TEST_FLAVOR=new-project "$cli" install cmake --project >/dev/null
[ "$("$cli" run cmake --version)" = 'new-project
--version' ]
"$cli" uninstall cmake --project
"$cli" uninstall cmake --local
[ "$("$cli" which cmake)" = "$SHLY_GLOBAL_PREFIX/bin/cmake" ]
"$cli" uninstall cmake --global
[ ! -L "$SHLY_GLOBAL_PREFIX/bin/cmake" ]
[ ! -e "$SHLY_GLOBAL_PREFIX/lib/shly/installed/cmake" ]

# Pre-receipt installs used numbered directories and links to published binaries.
legacy=$SHLY_GLOBAL_PREFIX/lib/shly/shly.123.0
mkdir -p "$legacy/bin"
cp "$SHLY_LEGACY_PROBE" "$legacy/bin/old-tool"
ln -s old-tool "$legacy/bin/old-companion"
ln -s "$legacy/bin/old-tool" "$SHLY_GLOBAL_PREFIX/bin/old-tool"
ln -s "$legacy/bin/old-companion" "$SHLY_GLOBAL_PREFIX/bin/old-companion"
cp "$SHLY_LEGACY_PROBE" "$SHLY_GLOBAL_PREFIX/bin/untracked"
if "$cli" uninstall untracked --global; then exit 1; fi
[ -x "$SHLY_GLOBAL_PREFIX/bin/untracked" ]
"$cli" uninstall old-tool --global
[ ! -L "$SHLY_GLOBAL_PREFIX/bin/old-tool" ]
[ ! -L "$SHLY_GLOBAL_PREFIX/bin/old-companion" ]
[ ! -e "$legacy" ]

printf '%s\n' 'Scoped CLI installation tests passed'
