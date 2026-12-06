@echo off
setlocal EnableExtensions DisableDelayedExpansion
for %%F in ("%~dp0..\src\shly.cmd") do set "library=%%~fF"
set "sandbox=%~dp0windows-test.%RANDOM%.%RANDOM%"
mkdir "%sandbox%" || exit /b 1
set "SHLY_STORE_DIR=%sandbox%\user store"
set "SHLY_GLOBAL_PREFIX=%sandbox%\global store"
rem Keep separately installed development tools off PATH during the offline test.
set "PATH=%SystemRoot%\System32;%SystemRoot%;%SystemRoot%\System32\Wbem"
set "original_path=%PATH%"
mkdir "%sandbox%\project" "%sandbox%\project\nested" "%sandbox%\temporary" || goto failed
set "TEMP=%sandbox%\temporary"
set "SHLY_RECIPE_SOURCE=%~dp0fixtures\windows-recipes"
call "%library%" shly_has_executable cmd.exe || goto failed
call "%library%" shly_has_executable missing-shly-test-command
if not errorlevel 1 goto failed
call "%library%" shly_has_executable
if not errorlevel 2 goto failed
call "%library%" shly_recipe_id demo > "%sandbox%\output"
if errorlevel 1 goto failed
set /p "output=" < "%sandbox%\output"
if not "%output%"=="demo@1.0" goto failed
pushd "%sandbox%\project" || goto failed
call "%library%" init || goto failed_pop
call "%library%" init >nul 2>nul
if not errorlevel 1 goto failed_pop
call "%library%" install demo --project || goto failed_pop
call "%library%" which demo > "%sandbox%\output"
if errorlevel 1 goto failed_pop
set /p "output=" < "%sandbox%\output"
if not "%output%"=="%CD%\.shly\packages\demo@1.0\bin\demo.cmd" goto failed_pop
pushd nested
call "%library%" run demo "hello world" 0 > "%sandbox%\output"
if errorlevel 1 goto failed_pop
set /p "output=" < "%sandbox%\output"
if not "%output%"=="hello world" goto failed_pop
call "%library%" run demo "" 23 >nul
if not errorlevel 23 goto failed_pop
if errorlevel 24 goto failed_pop
popd
call "%library%" shly_env_file_path shly.windows.env default >nul || goto failed_pop
call "%library%" shly_env_run_file shly.windows.env default demo test 0 >nul || goto failed_pop
call "%library%" uninstall demo --project || goto failed_pop
call "%library%" which demo >nul 2>nul
if not errorlevel 127 goto failed_pop
call "%library%" install demo --local || goto failed_pop
call "%library%" shly_env_define build demo@1.0 || goto failed_pop
call "%library%" shly_env_run build demo test 0 >nul || goto failed_pop
call "%library%" install demo --global || goto failed_pop
call "%library%" uninstall demo --local || goto failed_pop
call "%library%" which demo > "%sandbox%\output"
if errorlevel 1 goto failed_pop
set /p "output=" < "%sandbox%\output"
if not "%output%"=="%SHLY_GLOBAL_PREFIX%\packages\demo@1.0\bin\demo.cmd" goto failed_pop
call "%library%" uninstall demo --global || goto failed_pop
call "%library%" shly_env_define ../escape demo@1.0
if not errorlevel 2 goto failed_pop
rem Missing packages and invalid names must preserve an existing environment.
call "%library%" shly_env_define build missing@1
if not errorlevel 1 goto failed_pop
call "%library%" shly_env_run build demo still-present 0 >nul || goto failed_pop
call "%library%" shly_env_define con demo@1.0
if not errorlevel 2 goto failed_pop
call "%library%" shly_env_define ";invalid" demo@1.0
if not errorlevel 2 goto failed_pop
rem Cached installs must not invoke the installer a second time.
> "%sandbox%\fail.cmd" echo @exit /b 19
call "%library%" shly_store_install demo@1.0 "%sandbox%\fail.cmd" >nul || goto failed_pop
call "%library%" shly_store_install demo@4.5.0+shly.1 "%SHLY_RECIPE_SOURCE%\demo\1.0.cmd" >nul || goto failed_pop
call "%library%" shly_store_install broken@1 "%sandbox%\fail.cmd" >nul 2>nul
if not errorlevel 19 goto failed_pop
if exist "%SHLY_STORE_DIR%\packages\broken@1\.shly-complete" goto failed_pop
if exist "%SHLY_STORE_DIR%\packages\broken@1.lock" goto failed_pop
rem A manifest must reject command text without executing it.
> shly.windows.env echo demo@1.0^&echo unsafe
call "%library%" which demo >nul 2>nul
if not errorlevel 1 goto failed_pop
type nul > shly.windows.env
rem Direct files, non-executable extensions, directories, and quoted PATH entries.
> "%sandbox%\plain.txt" echo text
mkdir "%sandbox%\folder.cmd"
call "%library%" shly_has_executable "%sandbox%\plain.txt"
if not errorlevel 1 goto failed_pop
call "%library%" shly_has_executable "%sandbox%\folder.cmd"
if not errorlevel 1 goto failed_pop
call "%library%" shly_has_executable "%ComSpec%" || goto failed_pop
call "%library%" shly_has_executable "*.exe"
if not errorlevel 2 goto failed_pop
if not "%PATH%"=="%original_path%" goto failed_pop
set "PATH="%SystemRoot%\System32""
call "%library%" shly_has_executable cmd.exe || goto failed_pop
set "PATH=%original_path%"
if not "%PATH%"=="%original_path%" goto failed_pop
popd
rem This directory was created by this test under its own test directory.
rmdir /s /q "%sandbox%"
echo Windows tests passed.
exit /b 0
:failed_pop
popd
:failed
>&2 echo Windows tests FAILED. Fixtures retained at "%sandbox%".
exit /b 1
