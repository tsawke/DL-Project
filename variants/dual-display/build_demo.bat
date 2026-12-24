@echo off
REM ===========================================================================
REM Build and Program Script for Simple Demo Module
REM ===========================================================================
REM LED Pattern: LED5, LED2, LED1, LED0 ON
REM 7-Segment:   3 3 _ 2 2 4 8 _
REM ===========================================================================

echo =====================================================
echo   Simple Demo - Build and Program for Ego1 Board
echo =====================================================
echo.
echo LED Pattern: LED5, LED2, LED1, LED0 will light up
echo 7-Segment:   3 3 _ 2 2 4 8 _
echo.

REM ---------------------------------------------------------------------------
REM 1. Environment Setup
REM ---------------------------------------------------------------------------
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
echo.

REM ---------------------------------------------------------------------------
REM 2. Build Demo Project
REM ---------------------------------------------------------------------------
echo [STEP 1/2] Building Simple Demo...
echo.

"%VIVADO_BAT%" -mode batch -source tcl\build_demo.tcl -notrace -log demo_build_log.txt -journal demo_build_journal.jou

REM Check if bitstream was generated
set DEMO_BIT=vivado_demo\simple_demo_proj.runs\impl_1\simple_demo.bit
if not exist "%DEMO_BIT%" (
    echo.
    powershell -Command "Write-Host '[ERROR] Bitstream generation failed!' -ForegroundColor Red"
    echo Please check demo_build_log.txt for errors.
    pause
    exit /b 1
)

echo.
powershell -Command "Write-Host '[SUCCESS] Bitstream generated!' -ForegroundColor Green"
echo.

REM ---------------------------------------------------------------------------
REM 3. Program FPGA
REM ---------------------------------------------------------------------------
echo [STEP 2/2] Programming FPGA...
echo.

REM Create temporary TCL script for programming
echo open_hw_manager > demo_program_temp.tcl
echo connect_hw_server -allow_non_jtag >> demo_program_temp.tcl
echo open_hw_target >> demo_program_temp.tcl
echo set_property PROGRAM.FILE {%DEMO_BIT%} [get_hw_devices xc7a35t_0] >> demo_program_temp.tcl
echo current_hw_device [get_hw_devices xc7a35t_0] >> demo_program_temp.tcl
echo program_hw_devices [get_hw_devices xc7a35t_0] >> demo_program_temp.tcl
echo close_hw_manager >> demo_program_temp.tcl

"%VIVADO_BAT%" -mode batch -source demo_program_temp.tcl -notrace -log demo_program_log.txt

REM Clean up temp file
del demo_program_temp.tcl 2>nul

REM Check programming result
findstr /C:"100%" demo_program_log.txt >nul 2>&1
if %ERRORLEVEL%==0 (
    echo.
    echo =====================================================
    powershell -Command "Write-Host '   *** PROGRAMMING SUCCESS! ***' -ForegroundColor Black -BackgroundColor Green"
    echo =====================================================
    echo.
    echo Your board should now show:
    echo   - LEDs: LED5, LED2, LED1, LED0 lit
    echo   - 7-Segment: 3 3 _ 2 2 4 8 _
    echo.
) else (
    echo.
    powershell -Command "Write-Host '[WARNING] Programming may have issues. Check demo_program_log.txt' -ForegroundColor Yellow"
    echo.
)

pause
