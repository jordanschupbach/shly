@echo off
setlocal EnableExtensions DisableDelayedExpansion
rem Optional network integration test. All install/build files stay in its sandbox.
for %%F in ("%~dp0..\src\shly.cmd") do set "library=%%~fF"
for %%F in ("%~dp0..\recipes") do set "SHLY_RECIPE_SOURCE=%%~fF"
set "sandbox=%~dp0windows-cmake.%RANDOM%.%RANDOM%"
mkdir "%sandbox%\project" "%sandbox%\temporary" || exit /b 1
set "TEMP=%sandbox%\temporary"
set "SHLY_STORE_DIR=%sandbox%\user"
set "SHLY_GLOBAL_PREFIX=%sandbox%\global"
pushd "%sandbox%\project" || exit /b 1
call "%library%" install cmake --project || goto failed
call "%library%" run cmake --version || goto failed
call "%library%" shly_install_recipe "%CD%\tools" cmake@4.5.0+shly.1 || goto failed
> CMakeLists.txt echo cmake_minimum_required(VERSION 3.20)
>> CMakeLists.txt echo project(shly_test NONE)
>> CMakeLists.txt echo install(FILES sample.txt DESTINATION share)
> sample.txt echo shly integration test
call "%library%" shly_install_cmake_project . "%CD%\tools" || goto failed
if not exist tools\share\sample.txt goto failed
popd
rem The sandbox is a freshly created directory under this test's own directory.
rmdir /s /q "%sandbox%"
echo Windows CMake integration test passed.
exit /b 0
:failed
popd
>&2 echo Windows CMake integration test FAILED. Files retained at "%sandbox%".
exit /b 1
