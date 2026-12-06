@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Kitware checksums: https://cmake.org/files/v4.5/cmake-4.5.0-SHA-256.txt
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
    set "platform=x86_64"
    set "digest=301b1728317ccd84e984b02e366a8293735bc5ac618757d3d8f58b578f062411"
    goto shly_cmake_download
)
if /i "%architecture%"=="ARM64" (
    set "platform=arm64"
    set "digest=7dba95db83ec1e8fa3f221c06454ebc692c8f06d93bf5fdf840113fa28018690"
    goto shly_cmake_download
)
if /i "%architecture%"=="x86" (
    set "platform=i386"
    set "digest=3f6506812e922b4ca4acfe37e57515c3002bfcd8fa429edeaca9cb223b54c8ef"
    goto shly_cmake_download
)
>&2 echo Unsupported Windows architecture.
exit /b 1

:shly_cmake_download
if not exist "%prefix%\." mkdir "%prefix%" || exit /b 1
mkdir "%prefix%\.cmake-download" 2>nul || exit /b 1
set "archive=%prefix%\.cmake-download\cmake.zip"
set "status=1"
call "%SHLY_CMD_LIBRARY%" shly__download_verified "https://cmake.org/files/v4.5/cmake-4.5.0-windows-%platform%.zip" "%digest%" "%archive%"
if errorlevel 1 goto shly_cmake_cleanup
rem Windows includes bsdtar, which extracts ZIP files as well as tar archives.
"%SystemRoot%\System32\tar.exe" -xf "%archive%" -C "%prefix%" --strip-components 1
if errorlevel 1 goto shly_cmake_cleanup
"%prefix%\bin\cmake.exe" --version >nul
set "status=%errorlevel%"
:shly_cmake_cleanup
if exist "%archive%" del /q "%archive%"
rmdir "%prefix%\.cmake-download"
exit /b %status%
