@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Optional network test: use only stock Windows commands and the downloaded TCC.
for %%F in ("%~dp0..\src\shly.cmd") do set "library=%%~fF"
for %%F in ("%~dp0..\recipes") do set "SHLY_RECIPE_SOURCE=%%~fF"
set "source=%~dp0fixtures\tinycc\hello.c"
set "sandbox=%~dp0windows-tinycc.%RANDOM%.%RANDOM%"
mkdir "%sandbox%\project with spaces" "%sandbox%\temporary" || exit /b 1
set "TEMP=%sandbox%\temporary"
set "SHLY_STORE_DIR=%sandbox%\user"
set "SHLY_GLOBAL_PREFIX=%sandbox%\global"
set "PATH=%SystemRoot%\System32;%SystemRoot%"
pushd "%sandbox%\project with spaces" || exit /b 1
call "%library%" install tinycc --project || goto failed
call "%library%" run tinycc -v || goto failed
call "%library%" which tcc || goto failed
call "%library%" run tinycc -o "%CD%\hello tool.exe" "%source%" || goto failed
"%CD%\hello tool.exe" "argument with spaces" || goto failed
call "%library%" run tcc -run "%source%" "argument with spaces" || goto failed
rem Verify the launcher also preserves the compiled program's failure status.
call "%library%" run tcc -run "%source%" wrong-argument
if not errorlevel 23 goto failed
if errorlevel 24 goto failed
rem A completed package must work without invoking another installer.
> "%sandbox%\fail.cmd" echo @exit /b 19
set "SHLY_STORE_DIR=%CD%\.shly"
call "%library%" shly_store_install tinycc@0.9.27+shly.1 "%sandbox%\fail.cmd" >nul || goto failed
call "%library%" uninstall tinycc --project || goto failed
set "SHLY_STORE_DIR=%sandbox%\user"
call "%library%" which tinycc >nul 2>nul
if not errorlevel 127 goto failed
call "%library%" which tcc >nul 2>nul
if not errorlevel 127 goto failed
if not exist .shly\packages\tinycc@0.9.27+shly.1\.shly-complete goto failed
popd
rem The sandbox was freshly created under this test's own directory.
rmdir /s /q "%sandbox%"
echo Windows TinyCC integration test passed.
exit /b 0
:failed
popd
>&2 echo Windows TinyCC integration test FAILED. Files retained at "%sandbox%".
exit /b 1
