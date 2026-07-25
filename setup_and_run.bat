@echo off
setlocal EnableExtensions DisableDelayedExpansion

title Beta Testing Manager
cd /d "%~dp0"

set "APP_ROOT=%~dp0"
set "MAIN_SCRIPT=%APP_ROOT%main.py"
set "REQ_FILE=%APP_ROOT%requirements.txt"
set "VENV_DIR=%APP_ROOT%venv"
set "VENV_PY=%VENV_DIR%\Scripts\python.exe"
set "REQ_STAMP=%VENV_DIR%\.requirements-installed"
set "PYTHON_INSTALL_VERSION=3.13.14"

echo.
echo ==================================================
echo   Beta Testing Manager - One-click launcher
echo ==================================================
echo.

if not exist "%MAIN_SCRIPT%" (
    echo ERROR: main.py is missing.
    echo Keep this launcher inside the Beta Testing Manager folder.
    goto failed
)

if not exist "%REQ_FILE%" (
    echo ERROR: requirements.txt is missing.
    echo Download or extract the complete project folder, then try again.
    goto failed
)

call :ensure_environment
if errorlevel 1 goto failed

call :ensure_requirements
if errorlevel 1 goto failed

if /i "%~1"=="--setup-only" (
    echo.
    echo Setup completed successfully.
    exit /b 0
)

echo.
echo Starting Beta Testing Manager...
echo You can minimise this window while the app is open.
echo.
"%VENV_PY%" "%MAIN_SCRIPT%"
set "APP_EXIT=%ERRORLEVEL%"

if not "%APP_EXIT%"=="0" (
    echo.
    echo ERROR: The app closed unexpectedly with exit code %APP_EXIT%.
    echo Review the message above, then run this launcher again.
    goto failed
)

exit /b 0

:ensure_environment
if exist "%VENV_PY%" (
    "%VENV_PY%" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 (
        echo [1/2] Private Python environment is ready.
        exit /b 0
    )
    echo [1/2] Repairing the private Python environment...
) else (
    echo [1/2] Creating a private Python environment...
)

call :find_python
if errorlevel 1 (
    call :install_python
    if errorlevel 1 exit /b 1
)

"%PYTHON_EXE%" %PYTHON_ARGS% -m venv --clear "%VENV_DIR%"
if errorlevel 1 (
    echo.
    echo ERROR: Windows could not create the private Python environment.
    exit /b 1
)

"%VENV_PY%" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
if errorlevel 1 (
    echo.
    echo ERROR: The private Python environment could not be verified.
    exit /b 1
)

exit /b 0

:find_python
set "PYTHON_EXE="
set "PYTHON_ARGS="

where py >nul 2>&1
if not errorlevel 1 (
    py -3 -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_EXE=py"
        set "PYTHON_ARGS=-3"
        exit /b 0
    )
)

where python >nul 2>&1
if not errorlevel 1 (
    python -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_EXE=python"
        exit /b 0
    )
)

if exist "%LocalAppData%\Programs\Python\Python312\python.exe" (
    "%LocalAppData%\Programs\Python\Python312\python.exe" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_EXE=%LocalAppData%\Programs\Python\Python312\python.exe"
        exit /b 0
    )
)

if exist "%LocalAppData%\Programs\Python\Python313\python.exe" (
    "%LocalAppData%\Programs\Python\Python313\python.exe" -c "import sys; raise SystemExit(0 if sys.version_info >= (3, 11) else 1)" >nul 2>&1
    if not errorlevel 1 (
        set "PYTHON_EXE=%LocalAppData%\Programs\Python\Python313\python.exe"
        exit /b 0
    )
)

exit /b 1

:install_python
echo.
echo Python 3.11 or newer was not found.
echo This launcher will now install Python %PYTHON_INSTALL_VERSION% for your Windows account.
echo.

where winget >nul 2>&1
if not errorlevel 1 (
    winget install --id Python.Python.3.13 --exact --source winget --scope user --silent --disable-interactivity --accept-source-agreements --accept-package-agreements
    if not errorlevel 1 goto python_installed
    echo.
    echo Windows Package Manager could not complete the install.
    echo Trying the official Python.org installer instead...
)

call :install_python_from_python_org
if errorlevel 1 (
    echo.
    echo ERROR: Python installation did not complete.
    echo Check your internet connection and run this launcher again.
    exit /b 1
)

:python_installed
call :find_python
if errorlevel 1 (
    echo.
    echo ERROR: Python was installed but could not be located.
    echo Restart Windows once, then run this launcher again.
    exit /b 1
)

exit /b 0

:install_python_from_python_org
set "PYTHON_INSTALLER=%TEMP%\BetaTestingManager-python-%PYTHON_INSTALL_VERSION%.exe"
set "PYTHON_INSTALL_URL=https://www.python.org/ftp/python/%PYTHON_INSTALL_VERSION%/python-%PYTHON_INSTALL_VERSION%-amd64.exe"
set "PYTHON_INSTALL_SHA256=C54D9B9BBB8A36E6489363DDD01139707FD781D72F1F9E90C7EC65D0061368E0"

if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" (
    set "PYTHON_INSTALL_URL=https://www.python.org/ftp/python/%PYTHON_INSTALL_VERSION%/python-%PYTHON_INSTALL_VERSION%-arm64.exe"
    set "PYTHON_INSTALL_SHA256=3090F98038F332CEECA0BA40D77B7A4D94A4A25B7107E6CF341547E91D983F18"
)

echo Downloading the official Python installer...
powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$ProgressPreference='SilentlyContinue'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri '%PYTHON_INSTALL_URL%' -OutFile '%PYTHON_INSTALLER%'"
if errorlevel 1 (
    if exist "%PYTHON_INSTALLER%" del /q "%PYTHON_INSTALLER%" >nul 2>&1
    exit /b 1
)

powershell.exe -NoLogo -NoProfile -NonInteractive -Command "$actual=(Get-FileHash -Algorithm SHA256 -LiteralPath '%PYTHON_INSTALLER%').Hash; if ($actual -ne '%PYTHON_INSTALL_SHA256%') { Write-Error 'Python installer security check failed.'; exit 1 }"
if errorlevel 1 (
    del /q "%PYTHON_INSTALLER%" >nul 2>&1
    exit /b 1
)

"%PYTHON_INSTALLER%" /quiet InstallAllUsers=0 TargetDir="%LocalAppData%\Programs\Python\Python313" PrependPath=0 Include_launcher=1 InstallLauncherAllUsers=0 Include_test=0 Shortcuts=0
set "PYTHON_INSTALL_EXIT=%ERRORLEVEL%"
del /q "%PYTHON_INSTALLER%" >nul 2>&1

if not "%PYTHON_INSTALL_EXIT%"=="0" exit /b 1
exit /b 0

:ensure_requirements
if exist "%REQ_STAMP%" (
    fc /b "%REQ_FILE%" "%REQ_STAMP%" >nul 2>&1
    if not errorlevel 1 (
        "%VENV_PY%" -c "import PyQt6, dateutil, obsws_python, pynput, supabase" >nul 2>&1
        if not errorlevel 1 (
            "%VENV_PY%" -m pip check >nul 2>&1
            if not errorlevel 1 (
                echo [2/2] App libraries are ready.
                exit /b 0
            )
        )
    )
)

echo [2/2] Installing app libraries ^(first launch may take a few minutes^)...
"%VENV_PY%" -m pip install --disable-pip-version-check --upgrade pip
if errorlevel 1 (
    echo.
    echo ERROR: pip could not be updated.
    exit /b 1
)

"%VENV_PY%" -m pip install --disable-pip-version-check -r "%REQ_FILE%"
if errorlevel 1 (
    echo.
    echo ERROR: App libraries could not be installed.
    echo Check your internet connection and run this launcher again.
    exit /b 1
)

copy /y "%REQ_FILE%" "%REQ_STAMP%" >nul
if errorlevel 1 (
    echo.
    echo ERROR: Setup completed, but its installation record could not be saved.
    exit /b 1
)

exit /b 0

:failed
echo.
echo Setup did not finish. This window will stay open so you can read the error.
pause
exit /b 1
