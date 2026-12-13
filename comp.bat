@echo off
pushd "%~dp0"
wsl sh ./comp.sh %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
