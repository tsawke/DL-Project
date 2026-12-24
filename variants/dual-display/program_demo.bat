@echo off
REM ===========================================================================
REM Program Simple Demo Bitstream to FPGA
REM ===========================================================================
REM LED Pattern: LED5, LED2, LED1, LED0 ON
REM 7-Segment:   3 3 _ 2 2 4 8 _
REM ===========================================================================
echo.
echo =====================================================
echo   Simple Demo - Program to Ego1 FPGA
echo =====================================================
echo.

REM Load settings
call "%~dp0load_settings.bat"
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Failed to load settings
    pause
    exit /b 1
)

REM Check if Vivado exists
if not exist "%VIVADO_BAT%" (
    echo [ERROR] Vivado not found at %VIVADO_BAT%
    pause
    exit /b 1
)

REM Check if bitstream exists
set DEMO_BIT=vivado_demo\simple_demo_proj.runs\impl_1\simple_demo.bit
if not exist "%DEMO_BIT%" (
    echo [ERROR] Demo bitstream not found!
    echo Expected: %DEMO_BIT%
    echo.
    echo Please run build_demo.bat first to generate the bitstream.
    pause
    exit /b 1
)

echo [INFO] Using Vivado: %VIVADO_BAT%
echo [INFO] Bitstream: %DEMO_BIT%
echo [INFO] Programming FPGA...
echo.

REM Program the FPGA
call "%VIVADO_BAT%" -mode batch -source tcl\program_demo.tcl -notrace -log demo_program_log.txt

if %ERRORLEVEL% EQU 0 (
    echo.
    echo =====================================================
    powershell -Command "Write-Host '   Programming Complete!' -ForegroundColor Black -BackgroundColor Green"
    echo =====================================================
    echo.
    echo Your board should now show:
    echo   - LEDs: LED5, LED2, LED1, LED0 lit
    echo   - 7-Segment: 3 3 _ 2 2 4 8 _
) else (
    echo.
    powershell -Command "Write-Host '[ERROR] Programming failed!' -ForegroundColor Red"
    echo Check demo_program_log.txt for details.
)

echo.
pause
