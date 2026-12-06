set windows-shell := ["cmd.exe", "/d", "/s", "/c"]

# Run all POSIX shell unit tests.
test:
    #!/bin/sh
    status=0
    found=0
    for test_script in test/*.sh; do
        [ -f "$test_script" ] || continue
        found=1
        if ! sh "$test_script"; then
            printf 'Failed: %s\n' "$test_script" >&2
            status=1
        fi
    done
    if [ "$found" -eq 0 ]; then
        printf '%s\n' 'No shell unit tests found in test/.' >&2
        exit 1
    fi
    exit "$status"

# Run the Windows user installer.
[windows]
install:
    @call install.cmd
