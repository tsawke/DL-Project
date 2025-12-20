@echo off
REM Program LED Test to Ego1 Board
echo.
echo =====================================================
echo   LED Test - Program Ego1 FPGA
echo =====================================================
echo.

set VIVADO_BIN=G:\Xilinx\Vivado\2024.2\bin\vivado.bat
set BIT_FILE=vivado_led_test\led_test_proj.runs\impl_1\led_test.bit

if not exist "%BIT_FILE%" (
    echo [ERROR] Bitstream not found. Run build_led_test.bat first.
    pause
    exit /b 1
)

echo [INFO] Programming LED test...
"%VIVADO_BIN%" -mode batch -source program_led_test.tcl -log program_led_test_log.txt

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
