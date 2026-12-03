#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/bin" "$fixture/bash home" "$fixture/zsh home" "$fixture/zsh config" "$fixture/sh home" "$fixture/project"
for utility in chmod grep mkdir mv rm rmdir sh; do
    ln -s "$(command -v "$utility")" "$fixture/bin/$utility"
done

# Serve the library from the checkout so the test can run offline.
cat > "$fixture/bin/curl" <<'EOF'
#!/bin/sh
while [ "$1" != -o ] && [ "$1" != -O ]; do shift; done
case $3 in
    https://raw.githubusercontent.com/jordanschupbach/shly/main/src/shly.sh) file=shly.sh ;;
    https://raw.githubusercontent.com/jordanschupbach/shly/main/src/shly) file=shly ;;
    *) exit 1 ;;
esac
if [ "${SHLY_TEST_FAIL_DOWNLOAD-}" = "$file" ]; then
    printf 'incomplete\n' > "$2"
    exit 1
fi
while IFS= read -r line; do printf '%s\n' "$line"; done < "$SHLY_TEST_SOURCE/$file" > "$2"
EOF
chmod +x "$fixture/bin/curl"
SHLY_TEST_SOURCE=$repo/src
export SHLY_TEST_SOURCE
PATH=$fixture/bin
export PATH

HOME="$fixture/bash home"
SHELL=/bin/bash
export HOME SHELL
printf '%s' 'existing_setting=preserved' > "$HOME/.bash_login"
if SHLY_TEST_FAIL_DOWNLOAD=shly sh "$repo/install.sh"; then
    printf '%s\n' 'A failed download should fail installation' >&2
    exit 1
fi
[ ! -e "$HOME/.bashrc" ]
[ ! -e "$HOME/.local/share/shly/shly.sh" ]
# shellcheck disable=SC2016
printf '%s\n' 'if [ -r "$HOME/.local/share/shly/shly.sh" ]; then . "$HOME/.local/share/shly/shly.sh"; fi # shly' > "$HOME/.bashrc"
sh "$repo/install.sh"
sh "$repo/install.sh"
[ ! -e "$HOME/.profile" ]
[ "$(grep -c '# shly$' "$HOME/.bashrc")" = 1 ]
[ "$(grep -c '# shly command$' "$HOME/.bashrc")" = 1 ]
[ "$(grep -c '# shly$' "$HOME/.bash_login")" = 1 ]
sh -c '. "$HOME/.bash_login" && [ "$existing_setting" = preserved ] && shly_has_executable sh'
sh -c '. "$HOME/.bashrc" && shly_has_executable sh && shly help' | grep -q 'init.*Create shly.env'
sh -ec '
    . "$1"
    cd "$2"
    shly init
    shly_env_run_file ./shly.env default sh -c "exit 0"
    printf "%s\n" "existing project" > shly.env
    if shly init; then exit 1; fi
    [ "$(grep -x "existing project" shly.env)" = "existing project" ]
' sh "$repo/install.sh" "$fixture/project"

mv "$fixture/bin/curl" "$fixture/bin/wget"
HOME="$fixture/zsh home" SHELL=/bin/zsh ZDOTDIR="$fixture/zsh config" sh "$repo/install.sh"
HOME="$fixture/zsh home" sh -c '. "$1" && shly_has_executable sh' sh "$fixture/zsh config/.zshrc"

HOME="$fixture/sh home" SHELL=/bin/sh sh "$repo/install.sh"
HOME="$fixture/sh home" sh -c '. "$HOME/.profile" && shly_has_executable sh'

printf '%s\n' 'shly installation tests passed'
