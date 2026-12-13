@echo off
pushd "%~dp0"
wsl sh ./clear.sh %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
