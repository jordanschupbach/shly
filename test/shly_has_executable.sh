#!/bin/sh
set -eu

. "$(dirname "$0")/../src/shly.sh"

test_dir=${TMPDIR:-/tmp}/shly-has-executable-test.$$
case $test_dir in
    /*) ;;
    *) test_dir=$PWD/$test_dir ;;
esac
mkdir -m 700 "$test_dir"

tool_dir="$test_dir/tool bin"
shadow_dir="$test_dir/shadow"

cleanup() {
    rm "$tool_dir/make" "$tool_dir/make.ran" "$shadow_dir/make" 2>/dev/null || :
    rmdir "$shadow_dir/cmake" "$shadow_dir" "$tool_dir" "$test_dir" 2>/dev/null || :
}
trap cleanup 0
trap 'exit 1' HUP INT TERM

mkdir "$tool_dir" "$shadow_dir"
mkdir "$shadow_dir/cmake"
: > "$shadow_dir/make"
cat > "$tool_dir/make" <<'EOF'
#!/bin/sh
: > "$0.ran"
EOF
chmod +x "$tool_dir/make"

expect_status() {
    expected=$1
    shift
    actual=0
    output=$(shly_has_executable "$@" 2>&1) || actual=$?

    if [ "$actual" -ne "$expected" ] || [ -n "$output" ]; then
        printf 'shly_has_executable [%s]: expected status %s and no output, got status %s and output [%s]\n' \
            "$*" "$expected" "$actual" "$output" >&2
        exit 1
    fi
}

(
    PATH=$shadow_dir:$tool_dir
    expect_status 0 make
    expect_status 1 cmake
    expect_status 1 ninja
    expect_status 0 "$tool_dir/make"
    expect_status 1 "$shadow_dir/make"
    expect_status 1 "$shadow_dir/cmake"

    PATH=$shadow_dir
    expect_status 1 make
    expect_status 2
    expect_status 2 ''
    expect_status 2 -v
    expect_status 2 make cmake

    cd "$tool_dir"
    PATH=$shadow_dir:
    expect_status 0 make
    PATH=:$shadow_dir
    expect_status 0 make
    PATH=
    expect_status 0 make
    unset PATH
    expect_status 1 make
    expect_status 0 ./make
)

if [ -f "$tool_dir/make.ran" ]; then
    printf '%s\n' 'shly_has_executable ran the executable during detection' >&2
    exit 1
fi

printf '%s\n' 'shly_has_executable tests passed'
