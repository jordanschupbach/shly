@if "%~1"=="" goto shly_activate
@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not "%~2"=="" goto shly_usage_error
if /i "%~1"=="help" goto shly_help
if /i "%~1"=="--help" goto shly_help
if /i "%~1"=="-h" goto shly_help
if /i "%~1"=="init" goto shly_init
goto shly_usage_error

:shly_help
echo Usage: shly ^<command^>
echo(
echo   help    Show this help
echo   init    Create shly.env in the current directory
exit /b 0

:shly_usage_error
call :shly_help >&2
exit /b 2

:shly_init
if exist shly.env goto shly_exists
mkdir .shly-init || exit /b 1
rem set /p writes the POSIX template without a Windows line ending.
> .shly-init\shly.env <nul set /p "=shly_project_environment() { [ "$1" = default ]; }"
for %%F in (.shly-init\shly.env) do (
    if "%%~zF"=="" goto shly_init_failed
    if "%%~zF"=="0" goto shly_init_failed
)
move /-y .shly-init\shly.env . <nul >nul || goto shly_init_failed
rmdir .shly-init
echo Created shly.env.
exit /b 0

:shly_init_failed
if exist .shly-init\shly.env del /q .shly-init\shly.env
rmdir .shly-init
>&2 echo Could not create shly.env.
exit /b 1

:shly_exists
>&2 echo shly.env already exists.
exit /b 1

:shly_activate
@rem AutoRun invokes this file without arguments.
@if /i "%SHLY_CMD_PATH%"=="%~dp0" exit /b 0
@set "SHLY_CMD_PATH=%~dp0"
@set "PATH=%~dp0;%PATH%"
@exit /b 0
