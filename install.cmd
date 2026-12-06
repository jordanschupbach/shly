@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not defined LOCALAPPDATA exit /b 1

set "install_dir=%LOCALAPPDATA%\shly"
set "staging=%install_dir%\.install"
mkdir "%staging%" || exit /b 1

set "url=https://raw.githubusercontent.com/jordanschupbach/shly/main/src/shly.cmd"
"%SystemRoot%\System32\curl.exe" -q --proto "=https" --proto-redir "=https" -fsSL -o "%staging%\shly.cmd" "%url%" || goto failed
for %%F in ("%install_dir%\shly.cmd") do set "target_attributes=%%~aF"
if "%target_attributes:~0,1%"=="d" goto failed
move /y "%staging%\shly.cmd" "%install_dir%\shly.cmd" >nul || goto failed

set "key=HKCU\Software\Microsoft\Command Processor"
set "hook=call "%%LOCALAPPDATA%%\shly\startup.cmd""
set "autorun_type="
set "autorun_command="
"%SystemRoot%\System32\reg.exe" query "%key%" /v AutoRun >"%staging%\autorun.txt" 2>nul
for /f "usebackq tokens=1,2,*" %%A in ("%staging%\autorun.txt") do if /i "%%A"=="AutoRun" (
    set "autorun_type=%%B"
    set "autorun_command=%%C"
)
setlocal EnableDelayedExpansion
if /i "!autorun_type!"=="REG_EXPAND_SZ" if "!autorun_command!"=="!hook!" (
    endlocal
    if not exist "%install_dir%\startup.cmd" goto failed
    goto installed
)
rem Write the original command as data, preserving operators and percent variables.
> "!staging!\startup.cmd" echo @rem Command Prompt startup managed by shly.
>> "!staging!\startup.cmd" echo @call "%%LOCALAPPDATA%%\shly\shly.cmd"
if defined autorun_command >> "!staging!\startup.cmd" echo @!autorun_command!
set "startup_status=!errorlevel!"
endlocal & set "startup_status=%startup_status%"
if not "%startup_status%"=="0" goto failed
rem Save the user's original configuration before changing the registry hook.
if defined autorun_type if not exist "%install_dir%\autorun-backup.reg" (
    "%SystemRoot%\System32\reg.exe" export "%key%" "%install_dir%\autorun-backup.reg" /y >nul || goto failed
)
if exist "%install_dir%\startup.cmd" (
    copy /y "%install_dir%\startup.cmd" "%install_dir%\startup.cmd.bak" >nul || goto failed
)
move /y "%staging%\startup.cmd" "%install_dir%\startup.cmd" >nul || goto failed

:register
"%SystemRoot%\System32\reg.exe" add "%key%" /v AutoRun /t REG_EXPAND_SZ /d "call \"%%LOCALAPPDATA%%\shly\startup.cmd\"" /f <nul >nul || goto failed
:installed
call :shly_user_path || goto failed
call :shly_powershell_profiles || goto failed
call :cleanup
echo Installed shly at "%install_dir%\shly.cmd" and added it to your user PATH.
echo Restart your terminal application to load the updated environment.
echo If it still uses the old PATH, sign out of Windows and sign back in.
exit /b 0

:shly_powershell_profiles
rem Profile setup is optional when no PowerShell installation is available.
rem Neither the batch library nor its normal commands invoke PowerShell.
set "powershell=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%powershell%" goto shly_powershell_available
for %%P in (pwsh.exe) do set "powershell=%%~$PATH:P"
if not defined powershell exit /b 0
:shly_powershell_available
set "profile_installer=%~dp0install-powershell.ps1"
if exist "%profile_installer%" goto shly_powershell_install
set "profile_installer=%staging%\install-powershell.ps1"
"%SystemRoot%\System32\curl.exe" -q --proto "=https" --proto-redir "=https" -fsSL -o "%profile_installer%" "https://raw.githubusercontent.com/jordanschupbach/shly/main/install-powershell.ps1" || exit /b 1
:shly_powershell_install
"%powershell%" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File "%profile_installer%"
exit /b %errorlevel%

:shly_user_path
rem Update only the saved user PATH, never the merged process or system PATH.
set "user_path="
set "user_path_type="
"%SystemRoot%\System32\reg.exe" query HKCU\Environment /v Path >"%staging%\path.txt" 2>nul
for /f "usebackq tokens=1,2,*" %%A in ("%staging%\path.txt") do if /i "%%A"=="Path" (
    set "user_path_type=%%B"
    set "user_path=%%C"
)
if not defined user_path_type set "user_path_type=REG_EXPAND_SZ"
if /i not "%user_path_type%"=="REG_SZ" if /i not "%user_path_type%"=="REG_EXPAND_SZ" exit /b 1
setlocal EnableDelayedExpansion
set "path_entries=;!user_path!;"
rem Substitutions are case-insensitive and match complete PATH entries.
if not "!path_entries:;%install_dir%;=!"=="!path_entries!" (endlocal & exit /b 0)
if not "!path_entries:;%%LOCALAPPDATA%%\shly;=!"=="!path_entries!" (endlocal & exit /b 0)
if defined user_path if not "!user_path:~-1!"==";" set "user_path=!user_path!;"
set "user_path=!user_path!!install_dir!"
rem REG.EXE uses backslash-escaped quotes in its command-line arguments.
set "user_path=!user_path:"=\"!"
if not exist "!install_dir!\environment-backup.reg" (
    "%SystemRoot%\System32\reg.exe" export HKCU\Environment "!install_dir!\environment-backup.reg" /y >nul 2>nul
    if errorlevel 1 (endlocal & exit /b 1)
)
"%SystemRoot%\System32\reg.exe" add HKCU\Environment /v Path /t !user_path_type! /d "!user_path!" /f >nul
set "path_status=!errorlevel!"
endlocal & exit /b %path_status%

:failed
call :cleanup
exit /b 1

:cleanup
if exist "%staging%\shly.cmd" del /q "%staging%\shly.cmd"
if exist "%staging%\autorun.txt" del /q "%staging%\autorun.txt"
if exist "%staging%\startup.cmd" del /q "%staging%\startup.cmd"
if exist "%staging%\path.txt" del /q "%staging%\path.txt"
if exist "%staging%\install-powershell.ps1" del /q "%staging%\install-powershell.ps1"
rmdir "%staging%"
exit /b
