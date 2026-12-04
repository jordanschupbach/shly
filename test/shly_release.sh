#!/bin/sh
set -eu

. "$(dirname "$0")/../src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM

mkdir "$fixture/bin" "$fixture/assets" "$fixture/archive"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" release' > "$fixture/assets/program"
cp "$fixture/assets/program" "$fixture/archive/program"
printf '%s\n' '#!/bin/sh' 'printf "%s\n" companion' > "$fixture/archive/companion"
tar -cf "$fixture/assets/tools.tar" -C "$fixture/archive" program companion

cat > "$fixture/bin/curl" <<'EOF'
#!/bin/sh
while [ "$#" -gt 1 ]; do
    case $1 in -o) output=$2; shift ;; esac
    shift
done
cp "$SHLY_TEST_RELEASES/${1##*/}" "$output"
EOF
chmod +x "$fixture/bin/curl"
PATH=$fixture/bin:$PATH
SHLY_TEST_RELEASES=$fixture/assets
export PATH SHLY_TEST_RELEASES

digest() {
    if shly_has_executable sha256sum; then
        sha256sum < "$1"
    else
        shasum -a 256 < "$1"
    fi
}

prefix="$fixture/prefix with spaces"
if shly__install_release_tool "$prefix" rejected https://example.invalid/program invalid; then
    printf '%s\n' 'A release with a bad checksum was accepted' >&2
    exit 1
fi
[ ! -e "$prefix/bin/rejected" ]

checksum=$(digest "$fixture/assets/program")
shly__install_release_tool "$prefix" standalone https://example.invalid/program "${checksum%% *}"
[ "$("$prefix/bin/standalone")" = release ]

checksum=$(digest "$fixture/assets/tools.tar")
shly__install_release_tool "$prefix" renamed https://example.invalid/tools.tar "${checksum%% *}" program companion
[ "$("$prefix/bin/renamed")" = release ]
[ "$("$prefix/bin/companion")" = companion ]

printf '%s\n' 'Release installation tests passed'
