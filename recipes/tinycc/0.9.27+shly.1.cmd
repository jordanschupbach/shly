@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Official releases: https://download.savannah.gnu.org/releases/tinycc/
rem SHA-256 values independently recorded in ScoopInstaller/Main bucket/tcc.json.
if "%~1"=="" exit /b 2
if not "%~2"=="" exit /b 2
if not defined SHLY_CMD_LIBRARY (
    >&2 echo Invoke this recipe through shly_install_recipe.
    exit /b 2
)
set "prefix=%~f1"
set "architecture=%PROCESSOR_ARCHITECTURE%"
if defined PROCESSOR_ARCHITEW6432 set "architecture=%PROCESSOR_ARCHITEW6432%"
if /i "%architecture%"=="AMD64" (
    set "platform=win64"
    set "digest=34a721949a2583fdff725312da092fa0f5f1f284b702e6f811c6954714faabb2"
    goto shly_tinycc_download
)
if /i "%architecture%"=="x86" (
    set "platform=win32"
    set "digest=02e2bfe8c272a549b15e4bfa4507bd7e05304692af1761db6c1e8e88af675651"
    goto shly_tinycc_download
)
>&2 echo The TinyCC Windows recipe supports x86 and x64 only.
exit /b 1

:shly_tinycc_download
if not exist "%prefix%\." mkdir "%prefix%" || exit /b 1
mkdir "%prefix%\.tinycc-download" 2>nul || exit /b 1
set "archive=%prefix%\.tinycc-download\tinycc.zip"
set "status=1"
call "%SHLY_CMD_LIBRARY%" shly__download_verified "https://download.savannah.gnu.org/releases/tinycc/tcc-0.9.27-%platform%-bin.zip" "%digest%" "%archive%"
if errorlevel 1 goto shly_tinycc_cleanup
if not exist "%prefix%\lib\tinycc\." mkdir "%prefix%\lib\tinycc"
if not exist "%prefix%\lib\tinycc\." goto shly_tinycc_cleanup
"%SystemRoot%\System32\tar.exe" -xf "%archive%" -C "%prefix%\lib\tinycc" --strip-components 1
if errorlevel 1 goto shly_tinycc_cleanup
"%prefix%\lib\tinycc\tcc.exe" -v >nul 2>nul
if errorlevel 1 goto shly_tinycc_cleanup
if not exist "%prefix%\bin\." mkdir "%prefix%\bin"
if not exist "%prefix%\bin\." goto shly_tinycc_cleanup
rem TinyCC finds headers and libraries relative to tcc.exe on Windows. Keep the
rem complete distribution together and preserve arguments in both launchers.
for %%T in (tinycc tcc) do (
    > "%prefix%\bin\%%T.cmd" echo @echo off
    >> "%prefix%\bin\%%T.cmd" echo @"%%~dp0..\lib\tinycc\tcc.exe" %%*
    >> "%prefix%\bin\%%T.cmd" echo @exit /b %%errorlevel%%
    if errorlevel 1 goto shly_tinycc_cleanup
)
set "status=0"
:shly_tinycc_cleanup
if exist "%archive%" del /q "%archive%"
rmdir "%prefix%\.tinycc-download"
exit /b %status%
