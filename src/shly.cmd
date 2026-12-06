@if "%~1"=="" goto shly_activate
@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "shly_library=%~f0"
set "SHLY_CMD_LIBRARY=%~f0"
if /i "%~1"=="help" goto shly_help
if /i "%~1"=="--help" goto shly_help
if /i "%~1"=="-h" goto shly_help
if /i "%~1"=="init" goto shly_init
if /i "%~1"=="which" goto shly_which
if /i "%~1"=="run" goto shly_run
if /i "%~1"=="install" goto shly_change_package
if /i "%~1"=="uninstall" goto shly_change_package
if "%~1"=="shly_has_executable" goto shly_has_executable
if "%~1"=="shly_store_install" goto shly_store_install
if "%~1"=="shly_env_define" goto shly_env_define
if "%~1"=="shly_env_run" goto shly_env_run
if "%~1"=="shly_env_file_path" goto shly_env_file_path
if "%~1"=="shly_env_run_file" goto shly_env_run_file
if "%~1"=="shly_recipe_id" goto shly_recipe_id
if "%~1"=="shly_install_recipe" goto shly_install_recipe
if "%~1"=="shly__download_verified" goto shly_download_verified
if "%~1"=="shly_install_cmake" goto shly_install_cmake
if "%~1"=="shly_install_cmake_project" goto shly_install_cmake_project
goto shly_usage_error

:shly_help
if not "%~2"=="" exit /b 2
echo Usage: shly ^<command^>
echo(
echo   help                             Show this help
echo   init                             Create shly.windows.env
echo   install PACKAGE --project^|--local^|--global
echo   uninstall PACKAGE --project^|--local^|--global
echo   which PROGRAM                    Print the selected executable path
echo   run PROGRAM [ARGS]               Run with shly tools on PATH
echo(
echo Batch library: call shly.cmd shly_FUNCTION [ARGS]
exit /b 0
:shly_usage_error
call :shly_help >&2
exit /b 2

:shly_init
if not "%~2"=="" goto shly_usage_error
if exist shly.windows.env (
    >&2 echo shly.windows.env already exists.
    exit /b 1
)
mkdir .shly-init 2>nul || exit /b 1
> .shly-init\shly.windows.env echo # Windows default environment: one NAME@VERSION per line.
move /-y .shly-init\shly.windows.env . <nul >nul
set "shly_status=%errorlevel%"
if exist .shly-init\shly.windows.env del /q .shly-init\shly.windows.env
rmdir .shly-init
if not "%shly_status%"=="0" exit /b 1
echo Created shly.windows.env.
exit /b 0

:shly_has_executable
if "%~2"=="" exit /b 2
if not "%~3"=="" exit /b 2
call :shly_find "%~2"
exit /b %errorlevel%

rem Resolve executable files using PATHEXT, including explicit paths.
:shly_find
set "shly_executable="
set "shly_name=%~1"
if not defined shly_name exit /b 2
if "%shly_name:~0,1%"=="-" exit /b 2
for /f "tokens=2 delims=*?" %%W in ("x%shly_name%x") do exit /b 2
for %%F in ("%shly_name%") do if not "%%~nxF"=="%shly_name%" goto shly_find_direct
set "shly_search=%PATH:"=%"
for %%D in ("." "%shly_search:;=" "%") do if not defined shly_executable call :shly_try "%%~D\%shly_name%"
goto shly_find_result
:shly_find_direct
call :shly_try "%shly_name%"
:shly_find_result
if not defined shly_executable exit /b 1
exit /b 0
:shly_try
for %%E in (%PATHEXT:;= %) do (
    if /i "%%E"=="%~x1" call :shly_candidate "%~1"
    if "%~x1"=="" call :shly_candidate "%~1%%E"
)
exit /b 0
:shly_candidate
if defined shly_executable exit /b 0
if not exist "%~1" exit /b 1
set "shly_attributes=%~a1"
if "%shly_attributes:~0,1%"=="d" exit /b 1
set "shly_executable=%~f1"
exit /b 0
rem Validate every name before using it as a path component.
:shly_label
set "shly_value=%~1"
if not defined shly_value exit /b 2
rem A separate character check prevents FOR /F's default comment handling
rem from accepting names starting with a semicolon.
setlocal EnableDelayedExpansion
set "shly_rest=!shly_value!"
for %%C in (a b c d e f g h i j k l m n o p q r s t u v w x y z 0 1 2 3 4 5 6 7 8 9 . _ + -) do if defined shly_rest set "shly_rest=!shly_rest:%%C=!"
if defined shly_rest (endlocal & exit /b 2)
endlocal
for /f "delims=abcdefghijklmnopqrstuvwxyz0123456789" %%V in ("%shly_value:~0,1%") do exit /b 2
for /f "delims=abcdefghijklmnopqrstuvwxyz0123456789._+-" %%V in ("%shly_value%") do exit /b 2
for /f "tokens=1 delims=." %%V in ("%shly_value%") do for %%D in (con prn aux nul com1 com2 com3 com4 com5 com6 com7 com8 com9 lpt1 lpt2 lpt3 lpt4 lpt5 lpt6 lpt7 lpt8 lpt9) do if /i "%%V"=="%%D" exit /b 2
if "%shly_value:~-1%"=="." exit /b 2
exit /b 0
:shly_id
set "shly_package_name="
set "shly_package_version="
for /f "tokens=1,2,* delims=@" %%A in ("%~1") do (
    set "shly_package_name=%%A"
    set "shly_package_version=%%B"
    if not "%%C"=="" exit /b 2
)
call :shly_label "%shly_package_name%" || exit /b 2
call :shly_label "%shly_package_version%" || exit /b 2
if not "%~1"=="%shly_package_name%@%shly_package_version%" exit /b 2
exit /b 0

:shly_root
set "shly_store=%SHLY_STORE_DIR%"
if not defined shly_store if defined LOCALAPPDATA set "shly_store=%LOCALAPPDATA%\shly\store"
if not defined shly_store exit /b 2
if "%shly_store:~0,2%"=="\\" goto shly_root_absolute
if not "%shly_store:~1,2%"==":\" exit /b 2
:shly_root_absolute
for %%F in ("%shly_store%") do set "shly_store=%%~fF"
if "%~1"=="create" if not exist "%shly_store%\." mkdir "%shly_store%" || exit /b 1
exit /b 0

:shly_store_install
shift
set "shly_id=%~1"
call :shly_id "%shly_id%" || exit /b 2
shift
set "shly_installer=%~1"
if not defined shly_installer exit /b 2
shift
set "shly_arguments="
:shly_store_arguments
if [%1]==[] goto shly_store_start
set "shly_arguments=%shly_arguments% %1"
shift
goto shly_store_arguments
:shly_store_start
call :shly_root create || exit /b 1
set "shly_prefix=%shly_store%\packages\%shly_id%"
if exist "%shly_prefix%\.shly-complete" goto shly_store_done
if not exist "%shly_store%\packages\." mkdir "%shly_store%\packages" || exit /b 1
mkdir "%shly_prefix%.lock" 2>nul || (
    >&2 echo Package is locked by another installation.
    exit /b 1
)
if not exist "%shly_prefix%\." mkdir "%shly_prefix%"
if not exist "%shly_prefix%\." goto shly_store_failed
rem A child cmd isolates the installer's variables. PREFIX is permanent.
"%ComSpec%" /d /s /c ""%shly_installer%" "%shly_prefix%"%shly_arguments%" >&2
set "shly_status=%errorlevel%"
if not "%shly_status%"=="0" goto shly_store_unlock
> "%shly_prefix%\.shly-complete" echo %shly_id%
if errorlevel 1 goto shly_store_failed
rmdir "%shly_prefix%.lock" || exit /b 1
:shly_store_done
echo %shly_prefix%
exit /b 0
:shly_store_failed
set "shly_status=1"
:shly_store_unlock
rmdir "%shly_prefix%.lock"
rem Incomplete payloads are unpublished and kept for an idempotent retry.
exit /b %shly_status%

:shly_env_define
shift
set "shly_environment=%~1"
call :shly_label "%shly_environment%" || exit /b 2
shift
call :shly_root create || exit /b 1
set "shly_manifest=%shly_store%\environments\%shly_environment%"
if not exist "%shly_store%\environments\." mkdir "%shly_store%\environments" || exit /b 1
mkdir "%shly_manifest%.lock" 2>nul || exit /b 1
type nul > "%shly_manifest%.lock\manifest"
:shly_define_next
if [%1]==[] goto shly_define_publish
call :shly_id "%~1" || goto shly_define_failed
if not exist "%shly_store%\packages\%~1\.shly-complete" goto shly_define_failed
>> "%shly_manifest%.lock\manifest" echo %~1
shift
goto shly_define_next
:shly_define_publish
move /y "%shly_manifest%.lock\manifest" "%shly_manifest%" >nul
set "shly_status=%errorlevel%"
goto shly_define_cleanup
:shly_define_failed
set "shly_status=1"
:shly_define_cleanup
if exist "%shly_manifest%.lock\manifest" del /q "%shly_manifest%.lock\manifest"
rmdir "%shly_manifest%.lock"
exit /b %shly_status%

rem Manifests are data: one ID per line, with blank lines and # comments.
rem Only expand manifest lines through CALL after restricting them to ID characters.
:shly_safe_entry
setlocal EnableDelayedExpansion
set "shly_rest=!shly_entry!"
for %%C in (a b c d e f g h i j k l m n o p q r s t u v w x y z 0 1 2 3 4 5 6 7 8 9 . _ + - @) do if defined shly_rest set "shly_rest=!shly_rest:%%C=!"
if defined shly_rest (endlocal & exit /b 2)
if not defined shly_entry (endlocal & exit /b 2)
endlocal
exit /b 0
:shly_read_environment
if not exist "%shly_manifest%" exit /b 1
for %%F in ("%shly_manifest%") do set "shly_attributes=%%~aF"
if "%shly_attributes:~0,1%"=="d" exit /b 1
set "shly_environment_failed="
for /f "usebackq eol=# delims=" %%I in ("%shly_manifest%") do (
    set "shly_entry=%%I"
    call :shly_environment_entry
    if errorlevel 1 set "shly_environment_failed=1"
)
if defined shly_environment_failed (
    >&2 echo Invalid or unavailable package in "%shly_manifest%".
    exit /b 1
)
exit /b 0
:shly_environment_entry
call :shly_safe_entry || exit /b 1
call :shly_id "%shly_entry%" || exit /b 1
if not exist "%shly_store%\packages\%shly_entry%\.shly-complete" exit /b 1
if defined shly_bins set "shly_bins=%shly_bins%;"
set "shly_bins=%shly_bins%%shly_store%\packages\%shly_entry%\bin"
exit /b 0

:shly_env_file_path
if "%~2"=="" exit /b 2
if not "%~3"=="default" exit /b 2
if not "%~4"=="" exit /b 2
for %%F in ("%~2") do (
    set "shly_manifest=%%~fF"
    set "SHLY_STORE_DIR=%%~dpF.shly"
)
call :shly_root || exit /b 1
set "shly_bins="
call :shly_read_environment || exit /b 1
if defined shly_bins echo %shly_bins%
exit /b 0

:shly_env_run_file
shift
if "%~1"=="" exit /b 2
for %%F in ("%~1") do (
    set "shly_manifest=%%~fF"
    set "SHLY_STORE_DIR=%%~dpF.shly"
)
shift
if not "%~1"=="default" exit /b 2
shift
call :shly_root || exit /b 1
set "shly_bins="
call :shly_read_environment || exit /b 1
goto shly_execute_environment
:shly_env_run
shift
call :shly_label "%~1" || exit /b 2
set "shly_environment=%~1"
shift
call :shly_root || exit /b 1
set "shly_manifest=%shly_store%\environments\%shly_environment%"
set "shly_bins="
call :shly_read_environment || exit /b 1
goto shly_execute_environment

:shly_selection
set "shly_bins="
set "shly_saved_store=%SHLY_STORE_DIR%"
set "shly_directory=%CD%"
:shly_project_search
if exist "%shly_directory%\shly.windows.env" goto shly_project_found
for %%F in ("%shly_directory%\..") do set "shly_parent=%%~fF"
if /i "%shly_parent%"=="%shly_directory%" goto shly_user_selection
set "shly_directory=%shly_parent%"
goto shly_project_search
:shly_project_found
set "SHLY_STORE_DIR=%shly_directory%\.shly"
call :shly_root || exit /b 1
set "shly_manifest=%shly_directory%\shly.windows.env"
call :shly_read_environment || exit /b 1
:shly_user_selection
set "SHLY_STORE_DIR=%shly_saved_store%"
call :shly_root || exit /b 1
set "shly_manifest=%shly_store%\environments\default"
if exist "%shly_manifest%" (
    call :shly_read_environment
    if errorlevel 1 exit /b 1
)
set "SHLY_STORE_DIR=%SHLY_GLOBAL_PREFIX%"
if not defined SHLY_STORE_DIR if defined ProgramData set "SHLY_STORE_DIR=%ProgramData%\shly"
call :shly_root || exit /b 1
set "shly_manifest=%shly_store%\environments\default"
if exist "%shly_manifest%" (
    call :shly_read_environment
    if errorlevel 1 exit /b 1
)
exit /b 0
:shly_which
if "%~2"=="" exit /b 2
if not "%~3"=="" exit /b 2
call :shly_selection || exit /b 1
if defined shly_bins set "PATH=%shly_bins%;%PATH%"
call :shly_find "%~2" || exit /b 127
echo %shly_executable%
exit /b 0
:shly_run
shift
call :shly_selection || exit /b 1
:shly_execute_environment
if "%~1"=="" exit /b 2
if defined shly_bins set "PATH=%shly_bins%;%PATH%"
call :shly_find "%~1" || exit /b 127
shift
set "shly_arguments="
:shly_run_arguments
if [%1]==[] goto shly_execute
set "shly_arguments=%shly_arguments% %1"
shift
goto shly_run_arguments
:shly_execute
"%ComSpec%" /d /s /c ""%shly_executable%"%shly_arguments%"
exit /b %errorlevel%

:shly_recipe_id
if "%~2"=="" exit /b 2
if not "%~3"=="" exit /b 2
call :shly_label "%~2" || exit /b 2
set "shly_program=%~2"
call :shly_recipe_work || exit /b 1
call :shly_recipe_file "%shly_program%/version" "%shly_work%\recipe" || goto shly_recipe_failed
set "shly_version="
set /p "shly_version=" < "%shly_work%\recipe"
call :shly_label "%shly_version%" || goto shly_recipe_failed
echo %shly_program%@%shly_version%
call :shly_recipe_cleanup
exit /b 0
:shly_install_recipe
if "%~2"=="" exit /b 2
if not "%~4"=="" exit /b 2
call :shly_id "%~3" || exit /b 2
set "shly_recipe_prefix=%~f2"
set "shly_recipe_package=%~3"
set "shly_recipe_relative=%shly_package_name%/%shly_package_version%.cmd"
call :shly_recipe_work || exit /b 1
call :shly_recipe_file "%shly_recipe_relative%" "%shly_work%\recipe.cmd" || goto shly_recipe_failed
"%ComSpec%" /d /s /c ""%shly_work%\recipe.cmd" "%shly_recipe_prefix%"" >&2
set "shly_status=%errorlevel%"
if not "%shly_status%"=="0" goto shly_recipe_finish
call :shly_id "%shly_recipe_package%"
call :shly_find "%shly_recipe_prefix%\bin\%shly_package_name%"
set "shly_status=%errorlevel%"
:shly_recipe_finish
call :shly_recipe_cleanup
exit /b %shly_status%
:shly_recipe_failed
>&2 echo Cannot read a Windows recipe or recipe version from the selected repository.
call :shly_recipe_cleanup
exit /b 1
:shly_recipe_work
if not defined TEMP exit /b 1
set "shly_attempt=0"
:shly_recipe_work_retry
set "shly_work=%TEMP%\shly.%RANDOM%.%RANDOM%"
mkdir "%shly_work%" 2>nul && exit /b 0
set /a shly_attempt+=1 >nul
if %shly_attempt% LSS 100 goto shly_recipe_work_retry
exit /b 1
:shly_recipe_cleanup
if exist "%shly_work%\recipe" del /q "%shly_work%\recipe"
if exist "%shly_work%\recipe.cmd" del /q "%shly_work%\recipe.cmd"
rmdir "%shly_work%"
exit /b 0
:shly_recipe_file
set "shly_source=%SHLY_RECIPE_SOURCE%"
if not defined shly_source set "shly_source=https://raw.githubusercontent.com/jordanschupbach/shly/main/recipes"
if /i "%shly_source:~0,8%"=="https://" goto shly_recipe_https
if not "%shly_source:~0,2%"=="\\" if not "%shly_source:~1,2%"==":\" exit /b 2
set "shly_relative=%~1"
copy /y "%shly_source%\%shly_relative:/=\%" "%~2" >nul
exit /b %errorlevel%
:shly_recipe_https
"%SystemRoot%\System32\curl.exe" -q --proto "=https" --proto-redir "=https" -fsSL "%shly_source%/%~1" -o "%~2"
exit /b %errorlevel%

:shly_change_package
set "shly_action=%~1"
set "shly_program=%~2"
call :shly_label "%shly_program%" || exit /b 2
if not "%~4"=="" exit /b 2
if "%~3"=="--project" goto shly_scope_project
if "%~3"=="--local" goto shly_scope_store
if not "%~3"=="--global" goto shly_usage_error
set "SHLY_STORE_DIR=%SHLY_GLOBAL_PREFIX%"
if not defined SHLY_STORE_DIR set "SHLY_STORE_DIR=%ProgramData%\shly"
goto shly_scope_store
:shly_scope_project
set "SHLY_STORE_DIR=%CD%\.shly"
set "shly_manifest=%CD%\shly.windows.env"
goto shly_scope_ready
:shly_scope_store
call :shly_root create || exit /b 1
if not exist "%shly_store%\environments\." mkdir "%shly_store%\environments" || exit /b 1
set "shly_manifest=%shly_store%\environments\default"
:shly_scope_ready
call :shly_root create || exit /b 1
mkdir "%shly_manifest%.lock" 2>nul || exit /b 1
set "shly_status=1"
set "shly_selected="
set "shly_scope_invalid="
set "shly_install_id="
if /i "%shly_action%"=="uninstall" goto shly_scope_write
"%ComSpec%" /d /s /c ""%shly_library%" shly_recipe_id "%shly_program%"" > "%shly_manifest%.lock\id"
if errorlevel 1 goto shly_scope_cleanup
set /p "shly_install_id=" < "%shly_manifest%.lock\id"
call :shly_id "%shly_install_id%" || goto shly_scope_cleanup
rem Adapter puts the library operation before the install prefix.
> "%shly_manifest%.lock\install.cmd" echo @echo off
>> "%shly_manifest%.lock\install.cmd" echo @call "%shly_library%" shly_install_recipe "%%~1" "%shly_install_id%"
"%ComSpec%" /d /s /c ""%shly_library%" shly_store_install "%shly_install_id%" "%shly_manifest%.lock\install.cmd"" > "%shly_manifest%.lock\prefix"
if errorlevel 1 goto shly_scope_cleanup
:shly_scope_write
type nul > "%shly_manifest%.lock\manifest"
if exist "%shly_manifest%" for /f "usebackq eol=# delims=" %%I in ("%shly_manifest%") do (
    set "shly_entry=%%I"
    call :shly_scope_entry
)
if defined shly_scope_invalid goto shly_scope_cleanup
if /i "%shly_action%"=="install" >> "%shly_manifest%.lock\manifest" echo %shly_install_id%
if /i "%shly_action%"=="uninstall" if not defined shly_selected goto shly_scope_cleanup
move /y "%shly_manifest%.lock\manifest" "%shly_manifest%" >nul
set "shly_status=%errorlevel%"
if "%shly_status%"=="0" echo Updated "%shly_manifest%".
:shly_scope_cleanup
for %%F in (id prefix install.cmd manifest) do if exist "%shly_manifest%.lock\%%F" del /q "%shly_manifest%.lock\%%F"
rmdir "%shly_manifest%.lock"
exit /b %shly_status%
:shly_scope_entry
call :shly_safe_entry
if errorlevel 1 goto shly_scope_invalid
call :shly_id "%shly_entry%"
if errorlevel 1 (
    set "shly_scope_invalid=1"
    exit /b 1
)
if "%shly_package_name%"=="%shly_program%" (
    set "shly_selected=1"
) else (
    >> "%shly_manifest%.lock\manifest" echo %shly_entry%
)
exit /b 0

:shly_scope_invalid
set "shly_scope_invalid=1"
exit /b 1

rem Download a pinned release using Windows curl and CertUtil. Never publish
rem unverified bytes at FILE; both the download and hash live in a private stage.
:shly_download_verified
if "%~2"=="" exit /b 2
if "%~4"=="" exit /b 2
if not "%~5"=="" exit /b 2
set "shly_url=%~2"
set "shly_digest=%~3"
set "shly_download=%~f4"
set "shly_algorithm=SHA256"
if /i "%shly_digest:~0,7%"=="sha512:" (
    set "shly_algorithm=SHA512"
    set "shly_digest=%shly_digest:~7%"
)
if /i not "%shly_url:~0,8%"=="https://" exit /b 2
call :shly_recipe_work || exit /b 1
set "shly_status=1"
"%SystemRoot%\System32\curl.exe" -q --proto "=https" --proto-redir "=https" -fsSL "%shly_url%" -o "%shly_work%\download" || goto shly_download_finish
"%SystemRoot%\System32\certutil.exe" -hashfile "%shly_work%\download" %shly_algorithm% > "%shly_work%\hash" 2>nul || goto shly_download_finish
set "shly_hash="
for /f "usebackq skip=1 delims=" %%H in ("%shly_work%\hash") do if not defined shly_hash set "shly_hash=%%H"
set "shly_hash=%shly_hash: =%"
if /i not "%shly_hash%"=="%shly_digest%" (
    >&2 echo Release checksum verification failed.
    goto shly_download_finish
)
if exist "%shly_download%" (
    >&2 echo Refusing to overwrite an existing download.
    goto shly_download_finish
)
move /-y "%shly_work%\download" "%shly_download%" <nul >nul
set "shly_status=%errorlevel%"
:shly_download_finish
for %%F in (download hash) do if exist "%shly_work%\%%F" del /q "%shly_work%\%%F"
rmdir "%shly_work%"
exit /b %shly_status%

:shly_install_cmake
if "%~2"=="" exit /b 2
if not "%~3"=="" exit /b 2
"%ComSpec%" /d /s /c ""%shly_library%" shly_install_recipe "%~2" cmake@4.5.0+shly.1"
exit /b %errorlevel%

rem CMake and the project's compiler/backend are build tools, not shly runtimes.
:shly_install_cmake_project
shift
set "shly_clone="
if "%~1"=="--git" (
    set "shly_clone=1"
    shift
)
if "%~1"=="" exit /b 2
set "shly_source=%~1"
shift
if "%~1"=="" exit /b 2
set "shly_build_prefix=%~f1"
shift
set "shly_arguments="
:shly_cmake_arguments
if [%1]==[] goto shly_cmake_start
set "shly_arguments=%shly_arguments% %1"
shift
goto shly_cmake_arguments
:shly_cmake_start
call :shly_recipe_work || exit /b 1
set "shly_build_work=%shly_work%"
set "shly_status=1"
if defined shly_clone goto shly_cmake_clone
for %%F in ("%shly_source%") do set "shly_source=%%~fF"
goto shly_cmake_configure
:shly_cmake_clone
call :shly_find git || goto shly_cmake_finish
"%shly_executable%" clone -- "%shly_source%" "%shly_build_work%\source" || goto shly_cmake_finish
set "shly_source=%shly_build_work%\source"
:shly_cmake_configure
if not exist "%shly_source%\CMakeLists.txt" goto shly_cmake_finish
call :shly_find "%shly_build_prefix%\bin\cmake"
if not errorlevel 1 goto shly_cmake_found
call :shly_find cmake
if not errorlevel 1 goto shly_cmake_found
"%ComSpec%" /d /s /c ""%shly_library%" shly_install_cmake "%shly_build_prefix%"" || goto shly_cmake_finish
call :shly_find "%shly_build_prefix%\bin\cmake" || goto shly_cmake_finish
:shly_cmake_found
set "shly_cmake=%shly_executable%"
"%shly_cmake%" -S "%shly_source%" -B "%shly_build_work%\build" %shly_arguments% "-DCMAKE_INSTALL_PREFIX=%shly_build_prefix%" || goto shly_cmake_finish
"%shly_cmake%" --build "%shly_build_work%\build" || goto shly_cmake_finish
"%shly_cmake%" --install "%shly_build_work%\build" --prefix "%shly_build_prefix%"
set "shly_status=%errorlevel%"
:shly_cmake_finish
rem Retain build trees for diagnosis rather than recursively deleting source files.
echo Build files: "%shly_build_work%" >&2
exit /b %shly_status%
:shly_activate
@rem AutoRun invokes this without arguments; changes must escape SETLOCAL.
@if /i "%SHLY_CMD_PATH%"=="%~dp0" exit /b 0
@set "SHLY_CMD_PATH=%~dp0"
@set "PATH=%~dp0;%PATH%"
@exit /b 0
