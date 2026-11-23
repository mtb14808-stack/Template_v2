@echo off
setlocal
for %%I in ("%~dp0..\..") do set "projectRoot=%%~fI"
if /i not "%CD%"=="%projectRoot%" goto native
if /i not "%~1"=="serve" goto native
if not "%~2"=="" goto native
node "%projectRoot%\tools\genRojoTree.js" --serve
exit /b %errorlevel%

:native
rojo.exe %*
exit /b %errorlevel%
