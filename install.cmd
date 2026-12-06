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
set "hook=if exist "%%LOCALAPPDATA%%\shly\shly.cmd" "%%LOCALAPPDATA%%\shly\shly.cmd""
set "autorun_type="
set "autorun_command="
"%SystemRoot%\System32\reg.exe" query "%key%" /v AutoRun >"%staging%\autorun.txt" 2>nul
for /f "usebackq tokens=1,2,*" %%A in ("%staging%\autorun.txt") do if /i "%%A"=="AutoRun" (
    set "autorun_type=%%B"
    set "autorun_command=%%C"
)
if not defined autorun_type goto register
setlocal EnableDelayedExpansion
if /i "!autorun_type!"=="REG_EXPAND_SZ" if "!autorun_command!"=="!hook!" (
    endlocal
    goto installed
)
echo Installed shly at "!install_dir!\shly.cmd". Your existing Command Prompt AutoRun is still active.
echo To load shly at startup, add this line to your existing startup script:
echo     call "%%LOCALAPPDATA%%\shly\shly.cmd"
endlocal
call :cleanup
exit /b 0

:register
"%SystemRoot%\System32\reg.exe" add "%key%" /v AutoRun /t REG_EXPAND_SZ /d "if exist \"%%LOCALAPPDATA%%\shly\shly.cmd\" \"%%LOCALAPPDATA%%\shly\shly.cmd\"" <nul >nul || goto failed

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
rmdir "%staging%"
exit /b
