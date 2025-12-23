@echo off
REM ===========================================================================
REM LED Test Hardware Build Script
REM ===========================================================================
REM Builds the standalone 'led_test' design to verify EGO1 board health.
REM Checks Clock, Buttons, Switches, Seven-Segment, and UART loopback.
REM ===========================================================================

echo =====================================================
echo   LED Test - Build for Ego1 Board
echo =====================================================
echo.

REM Load settings from settings.json
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

if not exist "%VIVADO_BAT%" (
    echo [ERROR] Vivado not found at %VIVADO_BAT%
    echo Please modify vivado.vivado_bat in settings.json.
    pause
    exit /b 1
)

echo [INFO] Using Vivado: %VIVADO_BAT%
echo [INFO] Building LED test design...
"%VIVADO_BAT%" -mode batch -source build_led_test.tcl -log led_test_log.txt

echo.
echo =====================================================
echo   Build Complete!
echo =====================================================
pause
