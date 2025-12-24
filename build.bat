@echo off
REM ===========================================================================
REM Build and Program Script for Ego1 Board
REM ===========================================================================
REM This script automates the Vivado build process:
REM 1. Synthesis (RTL -> Gate Level)
REM 2. Implementation (Place & Route)
REM 3. Bitstream Generation (.bit file)
REM ===========================================================================

echo =====================================================
echo   Matrix Calculator - Build for Ego1 Board
echo =====================================================
echo.

REM ---------------------------------------------------------------------------
REM 1. Environment Setup
REM ---------------------------------------------------------------------------
REM Load configuration from 'settings.json' via helper script.
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

REM Verify Vivado installation path
if not exist "%VIVADO_BAT%" (
    echo [ERROR] Vivado not found at %VIVADO_BAT%
    echo Please modify vivado.vivado_bat in settings.json to point to your Vivado installation.
    pause
    exit /b 1
)

echo [INFO] Using Vivado: %VIVADO_BAT%
echo [INFO] Starting Vivado build process...
echo [INFO] This may take 5-15 minutes depending on your system.
echo.

REM ---------------------------------------------------------------------------
REM 2. Execute Vivado Tcl Script
REM ---------------------------------------------------------------------------
"%VIVADO_BAT%" -mode batch -source tcl\build.tcl -notrace -log build_log.txt -journal build_journal.jou

echo.
echo =====================================================
echo   Build Complete!
echo =====================================================
echo.
echo Output files:
echo   - Bitstream: %BIT_FILE%
echo   - Synthesis Report: synthesis_utilization.rst
echo   - Implementation Report: implementation_utilization.rst
echo   - Timing Report: timing_summary.rst
echo.
echo To program the FPGA:
echo   1. Connect Ego1 board via USB
echo   2. Open Vivado Hardware Manager
echo   3. Open target -> Auto Connect
echo   4. Program device with the .bit file
echo.
pause
