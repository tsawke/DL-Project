@echo off
REM ===========================================================================
REM Simulation Launcher
REM ===========================================================================
REM Launches Vivado GUI for Behavioral Simulation.
REM Useful for debugging RTL logic before synthesis.
REM ===========================================================================

echo Starting Matrix Calculator Simulation in GUI...

REM ---------------------------------------------------------------------------
REM 1. Environment Configuration
REM ---------------------------------------------------------------------------
REM Load settings from settings.json
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

REM Add to PATH for this session
set "PATH=%VIVADO_BIN%;%PATH%"

if not exist "%VIVADO_BAT%" (
    echo.
    echo ERROR: Could not find vivado.bat at:
    echo %VIVADO_BAT%
    echo.
    echo Please edit settings.json and verify the vivado paths.
    pause
    exit /b 1
)

REM ---------------------------------------------------------------------------
REM 2. Launch Simulation Script
REM ---------------------------------------------------------------------------
echo [INFO] Using Vivado: %VIVADO_BAT%
echo Launching Vivado...
call vivado -mode batch -source tcl\run_sim_main.tcl -notrace

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo Vivado exited with error.
    pause
)
