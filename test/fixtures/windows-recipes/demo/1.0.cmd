@echo off
setlocal EnableExtensions DisableDelayedExpansion
if not exist "%~1\bin\." mkdir "%~1\bin" || exit /b 1
> "%~1\bin\demo.cmd" echo @echo off
>> "%~1\bin\demo.cmd" echo echo %%~1
>> "%~1\bin\demo.cmd" echo exit /b %%~2
exit /b 0
