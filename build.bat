@echo off
REM ===========================================================================
REM Build and Program Script for Ego1 Board
REM ===========================================================================
REM This script automates the Vivado build process:
REM 1. Synthesis (RTL -> Gate Level)
REM 2. Implementation (Place & Route)
REM 3. Bitstream Generation (.bit file)
REM ===========================================================================

REM Enable ANSI color codes in Windows 10+
for /F "tokens=4-5 delims=. " %%i in ('ver') do set VERSION=%%i.%%j
if "%VERSION%" GEQ "10.0" (
    REM Enable Virtual Terminal Processing for colors
    reg query HKCU\Console /v VirtualTerminalLevel >nul 2>&1 || (
        reg add HKCU\Console /v VirtualTerminalLevel /t REG_DWORD /d 1 /f >nul 2>&1
    )
)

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

REM ---------------------------------------------------------------------------
REM 3. Check for Timing Violations and Critical Errors
REM ---------------------------------------------------------------------------
set HAS_ERRORS=0

REM Check if timing_summary.rst exists
if exist timing_summary.rst (
    REM Check for failing endpoints (timing violations)
    findstr /C:"TNS Failing Endpoints" timing_summary.rst | findstr /V /C:" 0 " > nul 2>&1
    if not errorlevel 1 (
        set HAS_ERRORS=1
        echo [91m[CRITICAL ERROR] Timing violations detected! Check timing_summary.rst[0m
    )
    
    REM Check for negative WNS (Worst Negative Slack)
    findstr /R /C:"WNS.*-[0-9]" timing_summary.rst > nul 2>&1
    if not errorlevel 1 (
        set HAS_ERRORS=1
        echo [91m[CRITICAL ERROR] Negative WNS detected - Timing constraints not met![0m
    )
)

REM Check build_log.txt for critical errors
if exist build_log.txt (
    REM Check for synthesis/implementation errors
    findstr /I /C:"ERROR:" build_log.txt > nul 2>&1
    if not errorlevel 1 (
        set HAS_ERRORS=1
        echo [91m[CRITICAL ERROR] Build errors detected! Check build_log.txt[0m
    )
    
    REM Check for DRC errors
    findstr /C:"DRC finished with" build_log.txt | findstr /V /C:"0 Errors" > nul 2>&1
    if not errorlevel 1 (
        set HAS_ERRORS=1
        echo [91m[CRITICAL ERROR] DRC errors detected! Check build_log.txt[0m
    )
    
    REM Check if bitstream was generated successfully
    findstr /C:"write_bitstream completed successfully" build_log.txt > nul 2>&1
    if errorlevel 1 (
        set HAS_ERRORS=1
        echo [91m[CRITICAL ERROR] Bitstream generation failed![0m
    )
)

echo.
echo =====================================================
if %HAS_ERRORS%==1 (
    echo [91m   BUILD COMPLETED WITH ERRORS![0m
) else (
    echo [92m   Build Complete - No Critical Errors![0m
)
echo =====================================================
echo.
echo Output files:
echo   - Bitstream: %BIT_FILE%
echo   - Synthesis Report: synthesis_utilization.rst
echo   - Implementation Report: implementation_utilization.rst
echo   - Timing Report: timing_summary.rst
echo.
if %HAS_ERRORS%==1 (
    echo [91m*** PLEASE REVIEW THE ERRORS ABOVE BEFORE PROGRAMMING! ***[0m
    echo.
)
echo To program the FPGA:
echo   1. Connect Ego1 board via USB
echo   2. Open Vivado Hardware Manager
echo   3. Open target -^> Auto Connect
echo   4. Program device with the .bit file
echo.
pause

