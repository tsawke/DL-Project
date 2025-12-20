@echo off
REM Build LED Test for Ego1 Board
echo.
echo =====================================================
echo   LED Test - Build for Ego1 Board
echo =====================================================
echo.

set VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin\vivado.bat

if not exist "%VIVADO_BIN%" (
    echo [ERROR] Vivado not found
    pause
    exit /b 1
)

echo [INFO] Building LED test design...
"%VIVADO_BIN%" -mode batch -source build_led_test.tcl -log led_test_log.txt

echo.
echo =====================================================
echo   Build Complete!
echo =====================================================
pause
