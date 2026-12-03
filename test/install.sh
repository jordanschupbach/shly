#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/bin" "$fixture/bash home" "$fixture/zsh home" "$fixture/zsh config" "$fixture/sh home"
for utility in grep mkdir mv rm rmdir sh; do
    ln -s "$(command -v "$utility")" "$fixture/bin/$utility"
done

# Serve the library from the checkout so the test can run offline.
cat > "$fixture/bin/curl" <<'EOF'
#!/bin/sh
while [ "$1" != -o ] && [ "$1" != -O ]; do shift; done
[ "$3" = https://raw.githubusercontent.com/jordanschupbach/shly/main/src/shly.sh ] || exit 1
if [ "${SHLY_TEST_FAIL_DOWNLOAD-}" = 1 ]; then
    printf 'incomplete\n' > "$2"
    exit 1
fi
while IFS= read -r line; do printf '%s\n' "$line"; done < "$SHLY_TEST_LIBRARY" > "$2"
EOF
chmod +x "$fixture/bin/curl"
SHLY_TEST_LIBRARY=$repo/src/shly.sh
export SHLY_TEST_LIBRARY
PATH=$fixture/bin
export PATH

HOME="$fixture/bash home"
SHELL=/bin/bash
export HOME SHELL
printf '%s' 'existing_setting=preserved' > "$HOME/.bash_login"
if SHLY_TEST_FAIL_DOWNLOAD=1 sh "$repo/install.sh"; then
    printf '%s\n' 'A failed download should fail installation' >&2
    exit 1
fi
[ ! -e "$HOME/.bashrc" ]
[ ! -e "$HOME/.local/share/shly/shly.sh" ]
sh "$repo/install.sh"
sh "$repo/install.sh"
[ ! -e "$HOME/.profile" ]
[ "$(grep -c '# shly$' "$HOME/.bashrc")" = 1 ]
[ "$(grep -c '# shly$' "$HOME/.bash_login")" = 1 ]
sh -c '. "$HOME/.bash_login" && [ "$existing_setting" = preserved ] && shly_has_executable sh'
sh -c '. "$HOME/.bashrc" && shly_has_executable sh'

mv "$fixture/bin/curl" "$fixture/bin/wget"
HOME="$fixture/zsh home" SHELL=/bin/zsh ZDOTDIR="$fixture/zsh config" sh "$repo/install.sh"
HOME="$fixture/zsh home" sh -c '. "$1" && shly_has_executable sh' sh "$fixture/zsh config/.zshrc"

HOME="$fixture/sh home" SHELL=/bin/sh sh "$repo/install.sh"
HOME="$fixture/sh home" sh -c '. "$HOME/.profile" && shly_has_executable sh'

printf '%s\n' 'shly installation tests passed'
