@echo off
REM ===========================================================================
REM LED Test Programming Script
REM ===========================================================================
REM Programs the 'led_test.bit' to the FPGA for hardware verification.
REM ===========================================================================
echo.
echo =====================================================
echo   LED Test - Program Ego1 FPGA
echo =====================================================
echo.

REM Load settings from settings.json
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

if not exist "%LED_BIT_FILE%" (
    echo [ERROR] Bitstream not found at %LED_BIT_FILE%
    echo Run build_led_test.bat first.
    pause
    exit /b 1
)

echo [INFO] Using Vivado: %VIVADO_BAT%
echo [INFO] Programming LED test...
"%VIVADO_BAT%" -mode batch -source program_led_test.tcl -log program_led_test_log.txt

echo.
echo =====================================================
echo   Test Instructions:
echo =====================================================
echo   LED0 = Should BLINK (proves clock works)
echo   LED1 = Reset button state (HIGH when P15 pressed)
echo   LED2 = S0 button state (HIGH when R11 pressed)
echo   LED3 = S1 button state (HIGH when R17 pressed)
echo   LED4-6 = Switch states (SW0-SW2)
echo   LED7 = Fast BLINK
echo.
echo   Seven-Segment: Should show "8888" on first 4 digits
echo.
echo   UART: Loopback test - type in PuTTY and see echo
echo =====================================================
pause
