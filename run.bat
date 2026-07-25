@echo off
rem Compatibility launcher: setup_and_run.bat now handles both setup and startup.
call "%~dp0setup_and_run.bat" %*
exit /b %ERRORLEVEL%
