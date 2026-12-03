# shly development instructions

shly is a shell library for scripting in minimal environments. Keep library
functions usable on a stock installation of each supported platform without
installing dependencies or running a setup step.

- **Windows.** Write `src/shly.cmd` for the built-in Windows command
  interpreter (`cmd.exe`). Use batch syntax and commands shipped with Windows.
  Do not require PowerShell, WSL, Git Bash, or third-party utilities.
- **Linux and macOS.** Write `src/shly.sh` for POSIX `sh`. Use POSIX shell
  syntax and standard POSIX utilities available on both platforms. Avoid Bash
  or Zsh extensions and GNU-only command options.
- **Function names.** Use the `shly_` prefix for library functions, as
  in `shly_has_executable`.
- **Both platforms.** Keep runtimes, package managers, and other separately
  installed tools out of the library's runtime requirements.
