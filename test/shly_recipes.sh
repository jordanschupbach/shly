#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
. "$repo/src/shly.sh"
fixture=$(shly__work_dir "${TMPDIR:-/tmp}")
trap 'rm -rf "$fixture"' 0
trap 'exit 1' HUP INT TERM
SHLY_RECIPE_SOURCE=$fixture/recipes
SHLY_STORE_DIR=$fixture/store
export SHLY_RECIPE_SOURCE SHLY_STORE_DIR
mkdir -p "$SHLY_RECIPE_SOURCE/leaf" "$SHLY_RECIPE_SOURCE/middle" "$SHLY_RECIPE_SOURCE/top" "$SHLY_RECIPE_SOURCE/loop"

cat > "$SHLY_RECIPE_SOURCE/leaf/1.sh" <<'EOF'
shly_recipe_install() {
    mkdir "$1/bin" &&
        printf '%s\n' '#!/bin/sh' 'echo leaf-1' > "$1/bin/leaf" && chmod +x "$1/bin/leaf"
}
EOF
sed 's/leaf-1/leaf-2/g' "$SHLY_RECIPE_SOURCE/leaf/1.sh" > "$SHLY_RECIPE_SOURCE/leaf/2.sh"
printf '%s\n' 2 > "$SHLY_RECIPE_SOURCE/leaf/version"

cat > "$SHLY_RECIPE_SOURCE/middle/1.sh" <<'EOF'
shly_recipe_dependencies() {
    printf '%s\n' leaf@1
}
shly_recipe_install() {
    result=$(leaf) && mkdir "$1/bin" &&
        printf '%s\n' '#!/bin/sh' "echo middle-of-$result" > "$1/bin/middle" && chmod +x "$1/bin/middle"
}
EOF
cat > "$SHLY_RECIPE_SOURCE/top/1.sh" <<'EOF'
shly_recipe_dependencies() {
    printf '%s\n' middle@1 leaf@2 leaf@1
}
shly_build_top() {
    first=$(middle) && second=$(leaf) && mkdir "$1/bin" &&
        printf '%s\n' '#!/bin/sh' "echo $first $second" > "$1/bin/top" && chmod +x "$1/bin/top"
}
shly_recipe_install() {
    shly__install_built_tool "$1" top shly_build_top
}
EOF
printf '%s\n' 1 > "$SHLY_RECIPE_SOURCE/top/version"

mkdir "$fixture/project with spaces"
(
    cd "$fixture/project with spaces"
    sh "$repo/src/shly" install top --project >/dev/null
    [ "$(sh "$repo/src/shly" run top)" = 'middle-of-leaf-1 leaf-2' ]
    [ -x .shly/packages/leaf@1/bin/leaf ]
    [ -x .shly/packages/leaf@2/bin/leaf ]
    [ "$(grep -c '# shly-managed$' shly.env)" -eq 1 ]
    [ ! -e "$SHLY_STORE_DIR" ]
    # Loading an already-built project does not fetch its recipe or build dependencies again.
    [ "$(SHLY_RECIPE_SOURCE=$fixture/unavailable sh "$repo/src/shly" run top)" = 'middle-of-leaf-1 leaf-2' ]
)

cat > "$SHLY_RECIPE_SOURCE/loop/1.sh" <<'EOF'
shly_recipe_dependencies() { printf '%s\n' loop@2; }
EOF
cat > "$SHLY_RECIPE_SOURCE/loop/2.sh" <<'EOF'
shly_recipe_dependencies() { printf '%s\n' loop@1; }
EOF
if shly_store_install loop@1 shly_install_recipe loop@1 > /dev/null 2> "$fixture/error"; then
    exit 1
fi
grep -Fq 'Cyclic recipe dependency: loop@1 loop@2 loop@1' "$fixture/error"
[ ! -L "$SHLY_STORE_DIR/packages/loop@1" ]
[ ! -L "$SHLY_STORE_DIR/packages/loop@2" ]

printf '%s\n' 'Recipe dependency tests passed'
