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
call :cleanup
echo Installed shly at "%install_dir%\shly.cmd". Open a new Command Prompt to load it.
exit /b 0

:failed
call :cleanup
exit /b 1

:cleanup
if exist "%staging%\shly.cmd" del /q "%staging%\shly.cmd"
if exist "%staging%\autorun.txt" del /q "%staging%\autorun.txt"
if exist "%staging%\startup.cmd" del /q "%staging%\startup.cmd"
rmdir "%staging%"
exit /b
