# shly

shly is a public-domain library of shell scripts. It's intended for tooling to
set up environments and perform common tasks in a shell environment. The library
is designed to be simple, modular, and easy to use.

See [shly development instructions](AGENTS.md) for platform compatibility
and dependency requirements.

## Install shly

### NixOS and Home Manager

Add shly to your configuration's `flake.nix` inputs. The `follows` line uses
the Nixpkgs revision from your configuration.

```nix
inputs.shly = {
  url = "github:jordanschupbach/shly";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Expose `inputs` in your `outputs` function with
`outputs = inputs@{ nixpkgs, ... }: { ... };`. On NixOS, add
`specialArgs = { inherit inputs; };` to your `nixpkgs.lib.nixosSystem` call.
For a system-wide install, add the package to `configuration.nix`, merging it into your existing
`environment.systemPackages` list.

```nix
{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    inputs.shly.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
```

For a per-user install, pass `inputs` to Home Manager with
`home-manager.extraSpecialArgs = { inherit inputs; };` in your NixOS
configuration. With standalone Home Manager, set
`extraSpecialArgs = { inherit inputs; };` in the `homeManagerConfiguration`
call instead. Add this to your `home.nix` and merge the package into your
existing `home.packages` list. If Home Manager manages Bash, the optional
`initExtra` setting loads the library functions in interactive shells.
[Home Manager NixOS setup](https://nix-community.github.io/home-manager/installation/nixos.html), [standalone setup](https://nix-community.github.io/home-manager/nix-flakes/standalone.html).

```nix
{ inputs, pkgs, ... }:
let
  shly = inputs.shly.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  home.packages = [ shly ];
  programs.bash.initExtra = ''
    . "${shly}/share/shly/shly.sh"
  '';
}
```

Apply your configuration with `sudo nixos-rebuild switch --flake .#HOST`,
or `home-manager switch --flake .#PROFILE` for standalone Home Manager.
Replace `HOST` or `PROFILE` with your configuration name, then run `shly help`.

### Linux and macOS

Paste this command into Bash, Zsh, or a POSIX shell.

```sh
shly_install=$(curl -qfsSL https://raw.githubusercontent.com/jordanschupbach/shly/main/install.sh) && eval "$shly_install"
```

With `wget`, replace `curl -qfsSL` with `wget -qO-`.

The installer makes `shly` available immediately and adds a startup hook for
your login shell (`$SHELL`). Bash and Zsh load it in new interactive shells.
Other POSIX shells load it through `~/.profile` at login. Shell scripts can
load the library with `. "$HOME/.local/share/shly/shly.sh"`.

### Windows

Paste this command into Command Prompt on a Windows installation with the
[included `curl.exe`](https://learn.microsoft.com/en-us/windows/curl/).

```bat
curl.exe -qfsSL https://raw.githubusercontent.com/jordanschupbach/shly/main/install.cmd -o "%TEMP%\shly-install.cmd" && "%TEMP%\shly-install.cmd"
```

The installer adds `%LOCALAPPDATA%\shly` to your Windows user `PATH`, so
PowerShell can find `shly.cmd` as well as Command Prompt. It preserves existing
user `PATH` entries and saves the original environment registry settings in
`%LOCALAPPDATA%\shly\environment-backup.reg`. When PowerShell is installed, setup
also adds a PATH hook to the per-user, all-hosts `profile.ps1` files for Windows
PowerShell and PowerShell 7 in your Documents directory, including redirected
Documents folders. Existing profile content and encoding are preserved, with a
`.shly.bak` backup before the first edit. Reinstalling does not duplicate hooks.
The batch library itself does not require PowerShell.

Open a new PowerShell session to load the profile hook. Sessions started with
`-NoProfile` use the inherited PATH instead. For other shells, restart your
terminal application; if it still inherits the old `PATH`, sign out of Windows
and sign back in. To use shly immediately in an existing PowerShell session:

```powershell
$env:Path = "$env:LOCALAPPDATA\shly;$env:Path"
shly help
```

Your Command Prompt user AutoRun setting also calls
`%LOCALAPPDATA%\shly\startup.cmd`, which loads shly and then runs your previous
AutoRun command, if any. The installer saves the original registry configuration
in `%LOCALAPPDATA%\shly\autorun-backup.reg` before replacing an existing hook.
Reinstalling reuses the startup script without adding duplicate calls.
Windows uses the native batch library in `src/shly.cmd`; it does not
require PowerShell, WSL, Git Bash, or an additional shell.

From a checkout on Windows with `just` installed, run `just install` to invoke
the same `install.cmd` installer. It downloads shly from `main` and installs it
for your user account. Restart your terminal application after installation.

#### Windows commands and library

From a checkout, run `src\shly.cmd help` in Command Prompt. In another batch
script, use `call` so control returns to your script:

```bat
call src\shly.cmd shly_has_executable cmake
if errorlevel 1 echo CMake is unavailable.

set "SHLY_RECIPE_SOURCE=%CD%\recipes"
call src\shly.cmd install cmake --project
call src\shly.cmd run cmake --version
```

The native commands are `help`, `init`, `install`, `uninstall`, `which`, and
`run`. Bundled Windows recipes support CMake on x86, x64, and ARM64, and
TinyCC on x86 and x64. Other bundled recipes remain Linux/macOS-only; Windows never
attempts to execute their `.sh` files. Release downloads use the Windows-provided
`curl.exe`, `certutil.exe`, and `tar.exe`, with pinned SHA-256 checksums.

`init` creates `shly.windows.env`, a data file containing one pinned
`NAME@VERSION` per line. Blank lines and lines starting with `#` are ignored.
It lives alongside the POSIX `shly.env`, so a checkout can support both systems.
`install --project` installs into the current directory's `.shly` store and
updates its Windows manifest. `which` and `run` search upward for the nearest
Windows manifest, then select its tools before the user and global environments
and the inherited `PATH`. Command Prompt's current-directory lookup also applies.

The user store defaults to `%LOCALAPPDATA%\shly\store`; override it with an
absolute `SHLY_STORE_DIR`. Global installs use `%ProgramData%\shly`, or
`SHLY_GLOBAL_PREFIX` when set. Global writes require permission to that directory.
Tools are selected through `shly run`; installation does not change the system
`PATH`. Uninstall removes the selected manifest entry and keeps cached payloads.

Native library operations use the same `shly_` names, passed as the first
argument to `shly.cmd`:

```bat
call src\shly.cmd shly_store_install demo@1.0 "%CD%\install-demo.cmd"
call src\shly.cmd shly_env_define build demo@1.0
call src\shly.cmd shly_env_run build demo "argument with spaces"
call src\shly.cmd shly_env_file_path shly.windows.env default
call src\shly.cmd shly_env_run_file shly.windows.env default cmake --version
call src\shly.cmd shly_install_cmake "%CD%\tools"
call src\shly.cmd shly_install_cmake_project . "%CD%\tools"
```

An installer callback is a batch file or executable taking `PREFIX` followed
by optional arguments. It must return a nonzero exit status on failure. Store
installs print the permanent prefix, reuse completed packages, and lock each
package during installation. Failed payloads remain unpublished for an
idempotent retry. An interrupted process can leave a `.lock` directory; inspect
it and confirm no installer is running before manually removing it.

Windows recipes are trusted `<version>.cmd` files next to the corresponding
`version` file in `SHLY_RECIPE_SOURCE`. They receive `PREFIX` and must install
`PREFIX\bin\<package>` with an executable extension from `PATHEXT`. Recipes can
invoke the library using `call "%SHLY_CMD_LIBRARY%" shly_FUNCTION ...`; the
`shly__download_verified URL SHA256 FILE` helper verifies a download before
publishing it, and also accepts `sha512:HASH`. Standard batch quoting and escaping
rules apply to paths and command arguments. Batch callbacks run in a child
Command Prompt, and library calls keep environment changes local. CMake project
builds retain their temporary tree and print its location for inspection.

Run the offline Windows tests with `cmd.exe /d /c test\shly_windows.cmd`.
The optional `test\shly_windows_cmake.cmd` test downloads and runs the real
CMake release and builds a small project without a compiler.
`test\shly_windows_tinycc.cmd` downloads TinyCC, compiles and runs a C program
using the bundled C and Windows headers, and checks the `tcc` alias and `-run`.
Run `powershell.exe -NoProfile -File test\shly_powershell_profile.ps1` to test
profile creation, encoding preservation, and repeated installation offline.

Install TinyCC with `shly install tinycc --project` and compile with
`shly run tinycc -o hello.exe hello.c`. The `tcc` command is also available through
`shly run tcc`. The recipe preserves the complete upstream distribution, including
headers, libraries, and documentation. It uses the official TinyCC 0.9.27 Windows
release and requires no existing compiler. There is no native ARM64 Windows
archive in this release.

Both commands install for your user account. Run the same command again to
update shly from `main`.

## Command line

```text
shly help
shly init
```

Run `shly init` in your project directory to create a `shly.env` with an empty
`default` environment. Edit it to [declare your project’s tools](#project-environments).
If `shly.env` already exists, `init` exits with an error and preserves the file.

### Install and select tools

On Linux and macOS, `shly install` fetches the requested package's recipe from
the shly Git repository. See the [available recipes](#available-recipes) for
package names. Choose one scope:

```sh
shly install cmake --project
shly install cmake --local
shly install cmake --global
```

- `--project` installs under `.shly` in the current directory and adds the
  pinned package to the `default` environment in `shly.env`. It creates the
  file if needed. A managed entry takes precedence over a package of the same
  name in the hand-written default environment. Commit `shly.env` to share the
  declaration. Keep the `.shly` store out of version control.
- `--local` installs into `$HOME/.local`, with commands in `$HOME/.local/bin`.
- `--global` installs into `/usr/local`, with commands in `/usr/local/bin`.
  Run it with an account that can write there. Set `SHLY_GLOBAL_PREFIX` to
  use a different shared prefix.

`shly which` prints the selected executable. `shly run` uses the same search
order and passes the resulting `PATH` to the program and its subprocesses.
They search the default environment of the nearest `shly.env` in the current
directory or its parents, then the user prefix, the global prefix, and the
rest of `PATH`. Project environment files are trusted shell code and may
install missing declared dependencies when loaded.

```sh
shly which cmake
shly run cmake --version
```

### Uninstall tools

On Linux and macOS, choose the same scope you installed into.

```sh
shly uninstall cmake --project
shly uninstall cmake --local
shly uninstall cmake --global
```

`--project` removes the shly-managed declaration from the current directory's
`shly.env`. The versioned package remains cached in `.shly` for other
environments and dependencies. Edit `shly.env` directly to remove a hand-written
declaration.

`--local` and `--global` remove the package and the commands shly linked into
the selected prefix. Older installations can be removed when their executable
links identify a shly package directory. Packages installed directly into the
prefix by an older recipe may need manual cleanup. Uninstall works offline and
keeps cached build dependencies. Run `shly which cmake` to see whether another
scope still provides it.

### Available recipes

Use the package name with `shly install PACKAGE --project`. The command aliases
shown below are installed alongside their packages. Prebuilt recipes verify
the upstream release files with pinned SHA-256 checksums and select an archive
or executable for x86-64 or arm64 on Linux or macOS. The GitHub CLI release on
macOS uses the system `unzip` command.

| Package | Use |
| --- | --- |
| `cmake`, `make`, `ninja` | Configure and build software |
| `gcc`, `clang` | Compile C and C++. The GCC recipe targets Linux |
| `just` | Run project commands from a `justfile` |
| `task` | Run tasks from a Taskfile |
| `watchexec` | Rerun commands when files change |
| `ripgrep` | Search files by pattern with `rg` |
| `fd` | Find files and directories |
| `fzf` | Select items with fuzzy search |
| `zoxide` | Jump to frequently used directories |
| `bat` | View files with syntax highlighting |
| `jq` | Query and transform JSON |
| `yq` | Query and transform YAML |
| `sd` | Find and replace text |
| `glow` | Read Markdown in the terminal |
| `gh` | Work with GitHub repositories, issues, and pull requests |
| `lazygit` | Use Git from a terminal interface |
| `shellcheck` | Analyze shell scripts |
| `shfmt` | Format shell scripts |
| `ruff` | Lint and format Python |
| `golangci-lint` | Run Go linters |
| `uv` | Manage Python projects and dependencies, or run tools with `uvx` |
| `zellij` | Manage terminal panes and sessions |
| `starship` | Customize the shell prompt |
| `direnv` | Load project-specific shell environments |
| `chezmoi` | Manage dotfiles |
| `bottom` | Monitor system resources with `btm` |
| `dust` | Inspect disk usage |
| `hyperfine` | Benchmark commands |
| `age` | Encrypt files and generate keys with `age-keygen` |
| `dufs` | Serve files over HTTP |
| `mkcert` | Generate certificates for local HTTPS development |

### Recipes

Each package has a directory under `recipes/`. Its `version` file contains the
current recipe version on one line. The matching `<version>.sh` file defines the
POSIX shell function `shly_recipe_install PREFIX`, which installs the package
and provides its executable at `PREFIX/bin/<package>`. For example, see the
[CMake recipe](recipes/cmake/4.5.0%2Bshly.1.sh) and [Make recipe](recipes/make/4.4.1%2Bshly.1.sh).
Publish a new version when changing a recipe and keep older files available
for projects that declare them. Recipes can use `shly__extract_archive URL
DIGEST DIRECTORY [MEMBER...]` to download and verify archives using a SHA-256
hash or `sha512:HASH`.

For a standalone executable or executables inside an archive, use
`shly__install_release_tool PREFIX PROGRAM URL DIGEST [MEMBER...]`. The first
archive member becomes `PROGRAM`. Additional members keep their filenames.

A recipe can also define `shly_recipe_dependencies`. Print one pinned package
ID per line in the order its tools should appear on `PATH`.

```sh
shly_recipe_dependencies() {
    printf '%s\n' cmake@4.5.0+shly.1 make@4.4.1+shly.1
}
```

shly installs dependencies recursively and reuses matching packages in its
store. Project installs use the project's `.shly` store. Other installs use
the user store. Dependencies are available on `PATH` while the recipe builds.
Only the package you request is added to the project's default environment.

By default, shly uses `curl` to read the raw files from the repository's `main`
branch. Set `SHLY_RECIPE_SOURCE` to the absolute path of a local `recipes/`
directory or to an HTTPS URL that serves the raw recipe files. For example,
use a GitHub raw URL ending in `/<commit>/recipes` to select a fixed revision.
Recipes run as the account invoking shly, so use a repository you trust.

```sh
SHLY_RECIPE_SOURCE="$PWD/recipes" shly install cmake --project
```

#### GCC and Clang

```sh
shly install gcc --project
shly install clang --project
shly run clang --version
```

The [GCC recipe](recipes/gcc/15.2.0+shly.1.sh) builds GCC and G++ on x86-64 and
arm64 Linux using the GNU Make recipe. The
[Clang recipe](recipes/clang/21.1.8+shly.1.sh) builds Clang and Clang++ on x86-64
and arm64 Linux and macOS using the CMake and GNU Make recipes.

Both are native source builds and need a working host C and C++ toolchain,
including development headers and a linker. GCC requires a C++14 compiler and
Clang requires a C++17 compiler and a Python 3 interpreter at build time.
[GCC prerequisites](https://gcc.gnu.org/install/prerequisites.html),
[LLVM build requirements](https://releases.llvm.org/21.1.0/docs/GettingStarted.html),
[LLVM's Python requirement](https://github.com/llvm/llvm-project/blob/llvmorg-21.1.8/llvm/CMakeLists.txt#L920-L930).

On macOS, use the Xcode command-line tools. On NixOS, run from a development
shell that provides the host toolchain. Archive extraction requires `tar` with
xz support. These builds take time and several gigabytes of scratch space.
Set `SHLY_BUILD_JOBS` to change the default of two parallel jobs.

#### Ninja

```sh
shly install ninja --project
shly run ninja --version
```

The [Ninja recipe](recipes/ninja/1.13.2+shly.1.sh) builds from source on x86-64
and arm64 Linux and macOS. It uses the CMake and GNU Make recipes and needs a
working host C++ toolchain. On NixOS, run the install from a development shell
that provides the compiler and linker.

## Examples

`shly_has_executable` checks for an executable file on `PATH` or at an explicit
path. The [build tool example](examples/has_build_tool.sh) checks for `make`
and `cmake`. Run it from the repository root with either command.

```sh
sh examples/has_build_tool.sh
. ./examples/has_build_tool.sh
```

## Installing CMake projects

Source shly, pick a user-owned installation prefix, and install CMake there.

```sh
. ./src/shly.sh
prefix="$HOME/.local"
shly_install_recipe "$prefix" cmake@4.5.0+shly.1 && "$prefix/bin/cmake" --version
```

The CMake recipe exposes CMake at `PREFIX/bin/cmake` and reuses it on
subsequent calls. It downloads and verifies a Kitware binary for x86-64 or
arm64 Linux or macOS.
The download path requires `curl`, a `tar` that can unpack gzip archives, and
either `sha256sum` or `shasum`. The binary needs a compatible system runtime.

`shly_install_cmake_project` accepts a local source directory, or a Git
repository with `--git`. It uses CMake from the prefix or `PATH` and installs
CMake into the prefix if needed. Arguments after the prefix go to CMake's
configure step.

```sh
# Local checkout
shly_install_cmake_project ./my-project "$prefix" -DCMAKE_BUILD_TYPE=Release

# Git repository
shly_install_cmake_project --git "$repository_url" "$prefix"
```

The project needs its own build backend and dependencies, such as Make or
Ninja, a compiler, and any libraries it uses. Git is needed for `--git`.

## User store and environments

The store defaults to `$HOME/.shly`. Export `SHLY_STORE_DIR` to use a different
absolute path. shly creates the store with mode `0700` and checks that the
current user owns it. Store operations run without root access.

```sh
. ./src/shly.sh
shly_store_install cmake@4.5.0+shly.1 shly_install_recipe cmake@4.5.0+shly.1
shly_env_define build cmake@4.5.0+shly.1
shly_env_run build cmake --version
```

Use `shly_store_install NAME@VERSION INSTALLER [ARGS...]` with any shell
function or command that takes an install prefix as its first argument.
The installer should write to that prefix and return a nonzero status if
installation fails. shly publishes the prefix only after a successful install
and reuses it on future calls with the same ID. The version is a label you
choose, so use a new ID for a new release or build and pin the source in your
installer when you need reproducibility.

An environment records the package IDs you pass to
`shly_env_define NAME [NAME@VERSION...]`. Those packages must already exist
in the store. Names and versions start with a lowercase letter or digit and
can also contain dots, underscores, plus signs, and hyphens. A new declaration
with the same environment name replaces the previous one. `shly_env_run`
prepends the declared `bin` directories to `PATH` in order for a single
command. Use `shly_env_run build sh` to open a shell in the environment.

To install a CMake project into the store using your build environment, wrap
the project installer so the prefix goes in the right argument position.

```sh
install_project() {
    shly_install_cmake_project --git "$2" "$1"
}

shly_env_run build shly_store_install my-project@1.0.0 install_project "$repository_url"
shly_env_define run my-project@1.0.0
shly_env_run run my-project
```

## Project environments

[shly.env](shly.env) declares this repository's `default` environment with GNU
Make 4.4.1 and CMake 4.5.0. The first run installs missing packages into the
user store through `shly_install_recipe`. Both recipes verify their downloads.
On x86-64 and arm64 Linux, shly installs Make and its
musl loader from Alpine packages. On macOS, shly builds Make from GNU's source
archive with a local C compiler. CMake uses Kitware's binary distribution, with
a host glibc launcher on Linux systems that need it.

Run a command from the repository root with POSIX `sh`.

```sh
. ./src/shly.sh
SHLY_RECIPE_SOURCE="$PWD/recipes" shly_env_run_file ./shly.env default sh examples/has_build_tool.sh
```

With direnv, run `direnv allow .` to load the same `default` environment when
you enter the checkout. Changes to `shly.env` or `src/shly.sh` trigger a reload.

A project environment file is a trusted POSIX shell file that defines
`shly_project_environment`. Use a `case` on its first argument to select a
name, then call `shly_env_package NAME@VERSION INSTALLER [ARGS...]` once for each
package in `PATH` order. Chain package calls with `&&` to propagate failures.
`shly_env_file_path FILE NAME` prints the colon-separated `bin` directories for
shell integrations. Environment names in the file are local to that file.
